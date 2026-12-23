#!/bin/sh
# Cách dùng:  sh tao-thiep.sh [config.json] [--deploy] [--cf]
#      --cf: đưa lên Cloudflare Pages, không tạo project Firebase
#   1. Điền thông tin khách vào config.json  (THU để "" thì tự tính từ NGAY;
#      TEN_DU_AN: 6-30 ký tự, chữ thường/số/gạch ngang, dùng cho cả Firebase và Sheet)
#   2. Chạy lệnh: kiểm tra config > Firebase > Google Sheet > build thiệp
#      Thêm --deploy để đưa thiệp lên web luôn.
# Kết quả:  output/<ten>/public/index.html
#           logs/<ten>.log   (toàn bộ quá trình)
#           logs/<ten>.json  (các link)
# Chạy lại cùng TEN_DU_AN thì dùng lại Firebase và Sheet cũ.
TK_FIREBASE=hanthiep05@gmail.com
TK_SHEET=hanthiep05@gmail.com
ROOT=$(cd "$(dirname "$0")" && pwd)
die() { printf '\n%s\n\n' "$*" >&2; exit 1; }

FILE= DEPLOY= CF=
for a in "$@"; do
  case $a in
    --deploy) DEPLOY=1 ;;
    --cf) CF=1 ;;
    -*) die "Không hiểu tuỳ chọn $a" ;;
    *) FILE=$a ;;
  esac
done
[ -n "$FILE" ] || FILE=$ROOT/config.json
[ -f "$FILE" ] || die "Không thấy file $FILE"
FILE=$(cd "$(dirname "$FILE")" && pwd)/$(basename "$FILE")
cd "$ROOT" || exit 1
for c in node clasp $([ -n "$CF" ] || echo firebase); do command -v $c >/dev/null || die "Chưa cài $c"; done

ID=$(node -e 'const c=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8").replace(/^\uFEFF/,""));process.stdout.write(String(c.TEN_DU_AN||"").trim())' "$FILE") ||
  die "File config sai cú pháp JSON: $FILE"
printf '%s' "$ID" | grep -Eq '^[a-z][a-z0-9-]{4,28}[a-z0-9]$' ||
  die "TEN_DU_AN phải dài 6-30 ký tự: chữ thường, số, gạch ngang. Đang là: '$ID'"

mkdir -p logs "output/$ID"
FULL=output/$ID/config.day-du.json

# ghép config khách + Firebase + SHEET_URL thành file cho build.sh
ghep() { # $1 = chế độ: thu | that
  node - "$FILE" "$FULL" "$ID" "$1" "$CF" <<'JS'
const fs = require('fs');
const [file, full, id, mode, cf] = process.argv.slice(2);
const read = f => JSON.parse(fs.readFileSync(f, 'utf8').replace(/^\uFEFF/, ''));
const c = read(file);
if (cf) c.HOST = 'cloudflare';
if (mode === 'thu') { // giá trị tạm, chỉ để kiểm tra thông tin khách
  c.SHEET_URL = 'https://script.google.com/macros/s/x/exec';
  c.FIREBASE = Object.fromEntries(['apiKey','authDomain','projectId','storageBucket','messagingSenderId','appId'].map(k => [k, 'x']));
} else {
  c.SHEET_URL = read(`sheets/${id}/log.json`).SHEET_URL;
  if (!cf) c.FIREBASE = read(`output-firebase/${id}.json`).FIREBASE;
}
fs.writeFileSync(full, JSON.stringify(c, null, 2) + '\n');
JS
}

chay() {
  echo "=== $(date '+%Y-%m-%d %H:%M:%S')  $ID ==="
  echo "[1/4] Kiểm tra config"
  ghep thu || die "Không đọc được config"
  CHI_KIEM_TRA=1 sh build.sh "$FULL" || die "Sửa config rồi chạy lại. Chưa tạo gì trên Firebase/Google."
  [ -n "$CF" ] || firebase login:list 2>&1 | grep -qF "$TK_FIREBASE" ||
    die "Firebase phải đăng nhập $TK_FIREBASE. Chạy: firebase logout, rồi firebase login"
  clasp show-authorized-user 2>&1 | grep -qF "$TK_SHEET" ||
    die "Sheet phải đăng nhập $TK_SHEET. Chạy: clasp logout, rồi clasp login"
  if [ -n "$CF" ]; then
    echo "[2/4] Firebase: bỏ qua (dùng Cloudflare Pages)"
  else
    echo "[2/4] Firebase"
    sh tao-project.sh "$ID" || die "Lỗi ở bước Firebase"
  fi
  echo "[3/4] Google Sheet"
  sh tao-sheet.sh "$ID" || die "Lỗi ở bước Google Sheet"
  echo "[4/4] Build thiệp"
  ghep that || die "Thiếu kết quả Firebase hoặc Sheet"
  sh build.sh "$FULL" || die "Build lỗi"
  if [ -n "$DEPLOY" ]; then
    echo "Deploy ..."
    if [ -n "$CF" ]; then sh ../deploy-cf.sh "output/$ID" || die "Deploy lỗi"
    else (cd "output/$ID" && firebase deploy --only hosting --project "$ID") || die "Deploy lỗi"; fi
  fi
  node - "$ID" "$DEPLOY" "$CF" <<'JS'
const fs = require('fs');
const [id, deploy, cf] = process.argv.slice(2);
const s = JSON.parse(fs.readFileSync(`sheets/${id}/log.json`, 'utf8'));
const out = {
  name: id,
  web: `https://${id}.${cf ? 'pages.dev' : 'web.app'}`,
  daDeploy: !!deploy,
  sheet: s.sheet,
  script: s.script,
  SHEET_URL: s.SHEET_URL,
  ...(cf ? {} : { firebase: `https://console.firebase.google.com/project/${id}` }),
  file: `output/${id}/public/index.html`,
  luc: new Date().toLocaleString('vi-VN')
};
fs.writeFileSync(`logs/${id}.json`, JSON.stringify(out, null, 2) + '\n');
console.log('\n' + JSON.stringify(out, null, 2));
JS
  echo
  echo "Sheet MỚI: mở link script, chọn hàm setup > Run > Allow (1 lần)."
}

ST=logs/.$ID.status
{ (chay); echo $? >"$ST"; } 2>&1 | tee -a "logs/$ID.log"
CODE=$(cat "$ST"); rm -f "$ST"
exit "$CODE"
