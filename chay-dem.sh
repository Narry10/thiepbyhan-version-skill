#!/bin/sh
# Chạy qua đêm 5 đơn (24/12/2026). Log: chay-dem.log, tổng kết: ket-qua-dem.md
cd "$(dirname "$0")" || exit 1
sh wr.sh use hanthiep05 || { echo "Không chuyển được tài khoản hanthiep05" > chay-dem.log; exit 1; }
export CLOUDFLARE_ACCOUNT_ID=6c56370aaff78612cd5c1a643cc88d63
OUT=ket-qua-dem.md
echo "# Kết quả chạy đêm" > $OUT
for it in A10:thiepbyhan-tranphuonganh A11:thiepbyhan-nhutthy A11:thiepbyhan-minhhai A12:thiepbyhan-nguyetanh A16:thiepbyhan-hoanglinh; do
  v=${it%%:*}; id=${it##*:}
  echo "=== $v $id $(date +%H:%M:%S) ==="
  if (cd Version-$v && sh tao-thiep.sh khach/$id/config.json --cf --deploy); then st=OK; else st=LOI; fi
  echo "- $id ($v): $st — https://$id.pages.dev" >> $OUT
  [ -f Version-$v/logs/$id.json ] && sed 's/^/    /' Version-$v/logs/$id.json >> $OUT
done
echo "XONG $(date)" >> $OUT
