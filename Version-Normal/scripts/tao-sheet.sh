#!/bin/sh
# Cách dùng:  sh tao-sheet.sh <tên-sheet> [đường/dẫn/config.json]
# Tạo Google Sheet + Apps Script, deploy Web App, in ra SHEET_URL.
# Có đưa config.json thì tự ghi SHEET_URL vào đó.
# Chạy lại cùng tên thì dùng lại Sheet cũ và giữ nguyên SHEET_URL.
die() { printf '\n%s\n\n' "$*" >&2; exit 1; }

{ [ $# -ge 1 ] && [ $# -le 2 ]; } || [ $# -eq 4 ] || die "Cách dùng: sh tao-sheet.sh <tên-sheet> [config.json] [profile email]"
NAME=$1
printf '%s' "$NAME" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9_-]*$' ||
  die "Tên chỉ gồm chữ không dấu, số, - và _. Ví dụ: thiepbyhan-custom"
CONFIG=
if [ -n "$2" ]; then
  [ -f "$2" ] || die "Không thấy file $2"
  CONFIG=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
fi
command -v clasp >/dev/null || die "Chưa cài clasp: npm i -g @google/clasp"

SRC=$(cd "$(dirname "$0")" && pwd)
DIR=$SRC/sheets/$NAME
PROFILE=$3
sheet_cli() {
  if [ -n "$PROFILE" ]; then clasp -u "$PROFILE" "$@"; else clasp "$@"; fi
}
if [ -n "$PROFILE" ]; then
  printf '%s' "$PROFILE" | grep -Eq '^[a-zA-Z0-9_-]+$' || die "Tên profile không hợp lệ"
  sheet_cli show-authorized-user | grep -Fq "logged in as $4." || die "Cần đăng nhập đúng $4"
  DIR=$SRC/sheets/$PROFILE/$NAME
fi
mkdir -p "$DIR" && cd "$DIR" || die "Không tạo được thư mục $DIR"

if [ ! -f .clasp.json ]; then
  echo "Tạo Google Sheet $NAME ..."
  sheet_cli create-script --type sheets --title "$NAME" ||
    die "Không tạo được. Lần đầu dùng cần:
  1. clasp login
  2. Bật Apps Script API: https://script.google.com/home/usersettings"
fi

# In ngay cả khi lần đẩy mã hoặc triển khai sau đó bị lỗi xác thực.
node - <<'JS'
const p = require('./.clasp.json');
const id = [].concat(p.parentId || [])[0];
if (id) console.log('Google Sheet: https://docs.google.com/spreadsheets/d/' + id + '/edit');
if (p.scriptId) console.log('Apps Script: https://script.google.com/d/' + p.scriptId + '/edit');
JS

rm -f ./*.js ./*.gs
cp "$SRC/Code.gs" "$SRC/appsscript.json" . || die "Không chép được mã"
if [ -n "$PROFILE" ]; then
  # Giữ Sheet trong Drive của chủ tài khoản mới.
  sed '/^const FOLDER_ID =/d; /const id = SpreadsheetApp.getActiveSpreadsheet().getId();/d; /DriveApp.getFileById(id).moveTo/d' "$SRC/Code.gs" >Code.gs || die "Không tạo được mã Sheet"
fi
sheet_cli push -f || die "Không đẩy được mã lên. Hãy chạy lại."

if [ -f deploy-id.txt ]; then
  ID=$(cat deploy-id.txt)
  sheet_cli create-deployment -i "$ID" || die "Không cập nhật được bản deploy."
else
  OUT=$(sheet_cli --json create-deployment) || die "Không deploy được: $OUT"
  ID=$(printf '%s' "$OUT" | grep -o 'AKfy[A-Za-z0-9_-]*' | head -n 1)
  [ -n "$ID" ] || die "Không đọc được mã deploy: $OUT"
  printf '%s\n' "$ID" >deploy-id.txt
fi
URL=https://script.google.com/macros/s/$ID/exec

# Ghi log.json cạnh .clasp.json (clasp không đẩy file này lên)
node - "$NAME" "$URL" <<'JS' || die "Không ghi được log.json. SHEET_URL: $URL"
const fs = require('fs');
const [name, url] = process.argv.slice(2);
const p = JSON.parse(fs.readFileSync('.clasp.json', 'utf8'));
const sheetId = [].concat(p.parentId || [])[0];
fs.writeFileSync('log.json', JSON.stringify({
  name,
  sheet: sheetId ? `https://docs.google.com/spreadsheets/d/${sheetId}/edit` : '',
  script: `https://script.google.com/d/${p.scriptId}/edit`,
  SHEET_URL: url
}, null, 2) + '\n');
console.log('Đã ghi ' + process.cwd() + '/log.json');
JS

if [ -n "$CONFIG" ]; then
  node - "$CONFIG" "$URL" <<'JS' || die "Không ghi được vào config, hãy tự chép link bên dưới: $URL"
const fs = require('fs');
const [file, url] = process.argv.slice(2);
const c = JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
c.SHEET_URL = url;
fs.writeFileSync(file, JSON.stringify(c, null, 2) + '\n');
console.log('Đã ghi SHEET_URL vào ' + file);
JS
fi

sheet_cli open-script || echo "Mở đường dẫn script trong log để cấp quyền."
printf '\nSHEET_URL: %s\n' "$URL"
printf '\nSheet MỚI thì làm thêm 1 bước trong trang script vừa mở:\n  chọn hàm "setup" > Run > cho phép quyền.\nBước này cấp quyền cho Web App và chuyển Sheet vào thư mục Drive.\n'
