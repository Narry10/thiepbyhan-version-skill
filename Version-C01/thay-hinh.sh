#!/bin/sh
# Đổi hình nhanh cho một khách rồi dựng lại thiệp (và deploy nếu muốn).
#
# Cách dùng:
#   sh thay-hinh.sh <TEN_DU_AN> <ảnh chân dung> [--bando <ảnh bản đồ>] [--deploy]
# Ví dụ:
#   sh thay-hinh.sh thiepbyhan-anhthu ~/Downloads/thu.jpg
#   sh thay-hinh.sh thiepbyhan-anhthu thu.png --bando map.png --deploy
#   sh thay-hinh.sh thiepbyhan-anhthu --bando map.png         (chỉ đổi bản đồ)
#
# Ảnh gì cũng được (jpg/png/webp). build.sh tự cắt 276x336 và nén webp.
# Ảnh cũ của khách được cất vào khach/<tên>/goc/ trước khi bị thay.
# --deploy: đưa lên Cloudflare Pages (cùng link cũ).
die() { printf '\n%s\n\n' "$*" >&2; exit 1; }
ROOT=$(cd "$(dirname "$0")" && pwd)

[ $# -ge 2 ] || die "Cách dùng: sh thay-hinh.sh <TEN_DU_AN> <ảnh> [--bando <ảnh>] [--deploy]"
ID=$1; shift
ANH= BANDO= DEPLOY=
while [ $# -gt 0 ]; do
  case $1 in
    --deploy) DEPLOY=1 ;;
    --bando) shift; [ -n "$1" ] || die "--bando cần đường dẫn ảnh"; BANDO=$1 ;;
    -*) die "Không hiểu tuỳ chọn $1" ;;
    *) [ -z "$ANH" ] || die "Chỉ nhận một ảnh chân dung, thừa: $1"; ANH=$1 ;;
  esac
  shift
done
[ -n "$ANH" ] || [ -n "$BANDO" ] || die "Chưa có ảnh nào để thay"

DIR=$ROOT/khach/$ID
CONFIG=$DIR/config.json
[ -f "$CONFIG" ] || die "Không thấy $CONFIG (khách này chưa được tạo)"
command -v ffmpeg >/dev/null || echo "CHÚ Ý: chưa cài ffmpeg, ảnh sẽ được nhúng nguyên bản (nặng)."

# $1 = tên (anh | bando), $2 = file nguồn
thay() {
  [ -f "$2" ] || die "Không thấy file ảnh: $2"
  case $2 in
    *.[Jj][Pp][Gg]|*.[Jj][Pp][Ee][Gg]|*.[Pp][Nn][Gg]|*.[Ww][Ee][Bb][Pp]) ;;
    *) die "Chỉ nhận jpg, png, webp: $2" ;;
  esac
  EXT=$(printf '%s' "${2##*.}" | tr 'A-Z' 'a-z'); [ "$EXT" = jpeg ] && EXT=jpg
  mkdir -p "$DIR/goc"
  for e in webp png jpg jpeg; do # cất ảnh cũ, mỗi lần một bản có giờ
    [ -f "$DIR/$1.$e" ] && mv "$DIR/$1.$e" "$DIR/goc/$1-$(date +%Y%m%d-%H%M%S).$e"
  done
  cp "$2" "$DIR/$1.$EXT" || die "Không chép được ảnh"
  echo "Đã đặt $1: $DIR/$1.$EXT"
}
[ -n "$ANH" ] && thay anh "$ANH"
[ -n "$BANDO" ] && thay bando "$BANDO"

# dựng lại: dùng lại SHEET_URL của khách (đã có trong sheets/<tên>/log.json)
cd "$ROOT" || exit 1
FULL=output/$ID/config.day-du.json
[ -f "$FULL" ] || die "Chưa có $FULL, hãy chạy tao-thiep.sh cho khách này trước."
sh build.sh "$FULL" || die "Dựng thiệp lỗi"
if [ -n "$DEPLOY" ]; then
  sh ../deploy-cf.sh "output/$ID" || die "Deploy lỗi"
fi
