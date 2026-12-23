#!/bin/sh
# Đổi hình nhanh cho một khách rồi dựng lại thiệp (và deploy nếu muốn).
#
# Cách dùng:
#   sh thay-hinh.sh <TEN_DU_AN> [--oval ảnh] [--phongbi ảnh] [--nguoi ảnh] [--deploy]
#     --oval     ảnh trong khung oval (ảnh dọc, thường là ảnh chân dung)
#     --phongbi  ảnh trong phong bì hồng (ảnh ngang)
#     --nguoi    ảnh người đứng trên form xác nhận: TỰ CẮT NỀN + VIỀN TRẮNG
#                (chụp phông trơn cho dễ tách; PNG/WebP đã tách nền sẵn cũng được)
#     --deploy   đưa lên Cloudflare Pages (cùng link cũ)
# Ví dụ:
#   sh thay-hinh.sh thiepbyhan-baonhi --oval a.jpg --phongbi b.jpg --nguoi c.png --deploy
#
# Ảnh cũ của khách được cất vào khach/<tên>/goc/ trước khi bị thay.
# Muốn tách nền lại cho ảnh người: chạy lệnh với --nguoi và ảnh mới.
die() { printf '\n%s\n\n' "$*" >&2; exit 1; }
ROOT=$(cd "$(dirname "$0")" && pwd)

[ $# -ge 2 ] || die "Cách dùng: sh thay-hinh.sh <TEN_DU_AN> [--oval a] [--phongbi b] [--nguoi c] [--deploy]"
ID=$1; shift
OVAL= PB= NGUOI= DEPLOY=
while [ $# -gt 0 ]; do
  case $1 in
    --deploy) DEPLOY=1 ;;
    --oval) shift; OVAL=$1 ;;
    --phongbi) shift; PB=$1 ;;
    --nguoi) shift; NGUOI=$1 ;;
    *) die "Không hiểu: $1" ;;
  esac
  shift
done
[ -n "$OVAL$PB$NGUOI" ] || die "Chưa có ảnh nào để thay (--oval, --phongbi, --nguoi)"

DIR=$ROOT/khach/$ID
[ -f "$DIR/config.json" ] || die "Không thấy $DIR/config.json (khách này chưa được tạo)"
command -v ffmpeg >/dev/null || echo "CHÚ Ý: chưa cài ffmpeg, ảnh sẽ được nhúng nguyên bản (nặng)."

# $1 = anh1|anh2|anh3, $2 = file nguồn
thay() {
  [ -f "$2" ] || die "Không thấy file ảnh: $2"
  case $2 in
    *.[Jj][Pp][Gg]|*.[Jj][Pp][Ee][Gg]|*.[Pp][Nn][Gg]|*.[Ww][Ee][Bb][Pp]) ;;
    *) die "Chỉ nhận jpg, png, webp: $2" ;;
  esac
  EXT=$(printf '%s' "${2##*.}" | tr 'A-Z' 'a-z'); [ "$EXT" = jpeg ] && EXT=jpg
  mkdir -p "$DIR/goc"; T=$(date +%Y%m%d-%H%M%S)
  for e in webp png jpg jpeg; do
    [ -f "$DIR/$1.$e" ] && mv "$DIR/$1.$e" "$DIR/goc/$1-$T.$e"
  done
  if [ "$1" = anh3 ]; then # bỏ bản tách cũ để tách lại từ ảnh mới
    [ -f "$DIR/anh3-da-tach.webp" ] && mv "$DIR/anh3-da-tach.webp" "$DIR/goc/anh3-da-tach-$T.webp"
    rm -f "$DIR/anh3-da-tach.webp.preview.png"
  fi
  cp "$2" "$DIR/$1.$EXT" || die "Không chép được ảnh"
  echo "Đã đặt $1: $DIR/$1.$EXT"
}
[ -n "$OVAL" ] && thay anh1 "$OVAL"
[ -n "$PB" ] && thay anh2 "$PB"
[ -n "$NGUOI" ] && thay anh3 "$NGUOI"

cd "$ROOT" || exit 1
FULL=output/$ID/config.day-du.json
[ -f "$FULL" ] || die "Chưa có $FULL, hãy chạy tao-thiep.sh cho khách này trước."
sh build.sh "$FULL" || die "Dựng thiệp lỗi"
if [ -n "$DEPLOY" ]; then
  sh ../deploy-cf.sh "output/$ID" || die "Deploy lỗi"
fi
