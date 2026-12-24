#!/bin/sh
# Dựng (và deploy) các đơn A11 chưa làm, lọc từ sheet ngày 24/12/2026.
#   sh chay-don-cho.sh              chỉ dựng, xem lại trước
#   sh chay-don-cho.sh --deploy     dựng + tạo Sheet + deploy Cloudflare (tài khoản hanthiep05)
#   sh chay-don-cho.sh --deploy thiepbyhan-uyenvy   chỉ chạy một đơn
cd "$(dirname "$0")" || exit 1
DEPLOY=; ONLY=
for a in "$@"; do case $a in --deploy) DEPLOY=--deploy ;; *) ONLY=$a ;; esac; done
if [ -n "$DEPLOY" ]; then
  sh ../wr.sh use hanthiep05 || exit 1
  export CLOUDFLARE_ACCOUNT_ID=6c56370aaff78612cd5c1a643cc88d63
fi
for id in thiepbyhan-uyenvy thiepbyhan-thaoanh thiepbyhan-uyennhi thiepbyhan-ngochanthaibinh thiepbyhan-tranphuonganh thiepbyhan-nhutthy thiepbyhan-thanhtuyen thiepbyhan-minhhai thiepbyhan-daophuonglinh; do
  [ -z "$ONLY" ] || [ "$ONLY" = "$id" ] || continue
  echo "=== $id ==="
  sh tao-thiep.sh khach/$id/config.json --cf $DEPLOY || echo "!!! $id LỖI"
done
