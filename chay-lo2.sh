#!/bin/sh
# Lô 2: dựng + tạo Sheet/Script (chưa deploy). Đơn có patch thì vá rồi deploy riêng.
cd "$(dirname "$0")" || exit 1
sh wr.sh use hanthiep05 || exit 1
export CLOUDFLARE_ACCOUNT_ID=6c56370aaff78612cd5c1a643cc88d63
OUT=ket-qua-lo2.md; echo "# Kết quả lô 2" > $OUT
for it in A11:thiepbyhan-hongngan A11:thiepbyhan-cattuong A13:thiepbyhan-vuhonganh A14:thiepbyhan-thutrang A11:thiepbyhan-lytra A10:thiepbyhan-uyennhi A11:thiepbyhan-phuongthao; do
  v=${it%%:*}; id=${it##*:}; echo "=== $v $id $(date +%H:%M:%S) ==="
  st=LOI
  for try in 1 2 3; do
    if (cd Version-$v && sh tao-thiep.sh khach/$id/config.json --cf); then
      if [ -f Version-$v/khach/$id/patch.py ]; then PYTHONIOENCODING=utf8 python Version-$v/khach/$id/patch.py "Version-$v/output/$id/public/index.html" || { echo "PATCH LOI $id"; continue; }; fi
      if (cd Version-$v && sh ../deploy-cf.sh output/$id); then st=OK; break; fi
    fi
    sleep 20
  done
  echo "- $id ($v): $st — https://$id.pages.dev" >> $OUT
done
echo "XONG $(date)" >> $OUT
