#!/bin/sh
# Cách dùng:  sh tao-project.sh <project-id>
# Tạo project Firebase + web app, rồi xuất cấu hình ra output-firebase/<project-id>.json
# File xuất ra chỉ có mục FIREBASE: chép mục này vào config.json của khách.
# Project hoặc web app đã có thì dùng lại, chạy lại nhiều lần không sao.
cd "$(dirname "$0")" || exit 1
ID=$(printf '%s' "$1" | tr 'A-Z' 'a-z') # Firebase chỉ nhận chữ thường
die() { printf '\n%s\n\n' "$*" >&2; exit 1; }

[ $# -eq 1 ] || die "Cách dùng: sh tao-project.sh <project-id>"
printf '%s' "$ID" | grep -Eq '^[a-z][a-z0-9-]{4,28}[a-z0-9]$' ||
  die "Project ID phải dài 6-30 ký tự: chữ thường, số, dấu gạch ngang. Ví dụ: thiepbyhan-minhanh"
command -v node >/dev/null || die "Chưa cài Node.js"
command -v firebase >/dev/null || die "Chưa cài Firebase CLI: npm i -g firebase-tools"

# đọc kết quả --json của firebase từ stdin, in ra giá trị theo biểu thức r
lay() { node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const j=JSON.parse(s);if(j.status!=="success"){console.error(j.error);process.exit(1)}const r=j.result;console.log(eval(process.argv[1])||"")})' "$1"; }
export ID

LIST=$(firebase projects:list --json) || die "Không lấy được danh sách project. Chưa đăng nhập thì chạy: firebase login"
CO=$(printf '%s' "$LIST" | lay 'r.some(p=>p.projectId===process.env.ID)?"co":""') || die "Không đọc được danh sách project"
if [ -z "$CO" ]; then
  echo "Tạo project $ID ..."
  firebase projects:create "$ID" --display-name "$ID" ||
    die "Không tạo được project (xem firebase-debug.log). Thường do ID đã có người dùng hoặc hết lượt tạo project.
Nếu project đã hiện trong Google Cloud nhưng chưa có Firebase, chạy: firebase projects:addfirebase $ID
rồi chạy lại script này."
fi

APPS=$(firebase apps:list WEB --project "$ID" --json) || die "Không đọc được danh sách app của $ID"
APP=$(printf '%s' "$APPS" | lay '(r.find(a=>a.state!=="DELETED")||{}).appId') || die "Không đọc được danh sách app của $ID"
if [ -z "$APP" ]; then
  echo "Tạo web app ..."
  NEW=$(firebase apps:create WEB "$ID" --project "$ID" --json) || die "Không tạo được web app: $NEW"
  APP=$(printf '%s' "$NEW" | lay 'r.appId') || die "Không tạo được web app"
  [ -n "$APP" ] || die "Tạo web app xong nhưng không nhận được appId. Hãy chạy lại script."
fi

SDK=$(firebase apps:sdkconfig WEB "$APP" --project "$ID" --json) || die "Không lấy được cấu hình web app. Hãy chạy lại script."
printf '%s' "$SDK" | node -e '
const fs=require("fs");let s="";
process.stdin.on("data",d=>s+=d).on("end",()=>{
  const j=JSON.parse(s), sdk=(j.result||{}).sdkConfig||{}, id=process.env.ID;
  const need=["apiKey","authDomain","projectId","storageBucket","messagingSenderId","appId"];
  const miss=need.filter(k=>!sdk[k]);
  if(miss.length||sdk.projectId!==id){console.error("Cấu hình trả về thiếu hoặc sai: "+(miss.join(", ")||"projectId"));process.exit(1)}
  const keys=need.concat("measurementId").filter(k=>sdk[k]);
  fs.mkdirSync("output-firebase",{recursive:true});
  const file="output-firebase/"+id+".json";
  fs.writeFileSync(file,JSON.stringify({FIREBASE:Object.fromEntries(keys.map(k=>[k,sdk[k]]))},null,2)+"\n");
  console.log("Đã xuất "+file);
  if(!sdk.measurementId) console.log("Chưa có measurementId: muốn xem Analytics thì bật trong Console (Project settings > Integrations > Google Analytics) rồi chạy lại script này.");
})' || die "Không xuất được cấu hình"

echo "Xong. Chép mục FIREBASE vào config.json của khách, rồi chạy: sh build.sh"
