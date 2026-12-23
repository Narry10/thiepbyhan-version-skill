#!/bin/sh
# Đưa thiệp lên Cloudflare Pages (dùng cho mọi mẫu).
# Cách dùng:  sh deploy-cf.sh <thư mục thiệp> [tên-project]
#   Ví dụ:    sh deploy-cf.sh Version-A12/output/thiepbyhan-donghan
# Lần đầu:    npm i -g wrangler  rồi  wrangler login
# Link:       https://<tên-project>.pages.dev
die() { printf '\n%s\n\n' "$*" >&2; exit 1; }

[ $# -ge 1 ] && [ $# -le 2 ] || die "Cách dùng: sh deploy-cf.sh <thư mục thiệp> [tên-project]"
[ -f "$1/public/index.html" ] || die "Không thấy $1/public/index.html"
DIR=$(cd "$1" && pwd)
export NAME="${2:-$(basename "$DIR")}"
printf '%s' "$NAME" | grep -Eq '^[a-z0-9][a-z0-9-]{0,56}[a-z0-9]$' ||
  die "Tên project chỉ gồm chữ thường, số, gạch ngang. Đang là: '$NAME'"
command -v wrangler >/dev/null || die "Chưa cài wrangler: npm i -g wrangler"
wrangler whoami 2>&1 | grep -q 'not authenticated' && die "Chưa đăng nhập Cloudflare. Chạy: wrangler login"

# in ra tên miền của project NAME (rỗng nếu chưa có project)
ten_mien() {
  wrangler pages project list --json | node -e '
let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
  const p=JSON.parse(s.slice(s.indexOf("["))).find(p=>(p["Project Name"]||p.name)===process.env.NAME);
  if(p) console.log(String(p["Project Domains"]||p.domains||"").match(/[a-z0-9-]+\.pages\.dev/)?.[0]||"");
})'
}

DOMAIN=$(ten_mien) || die "Không đọc được danh sách project Cloudflare"
if [ -z "$DOMAIN" ]; then
  echo "Tạo project Cloudflare Pages $NAME ..."
  # --force: wrangler mới mặc định chuyển sang Workers, cờ này giữ đúng Pages
  wrangler pages project create "$NAME" --production-branch main --force || die "Không tạo được project $NAME"
  DOMAIN=$(ten_mien)
fi

# chạy từ trong thư mục thiệp để wrangler không đọc nhầm cấu hình nơi khác
(cd "$DIR" && wrangler pages deploy public --project-name "$NAME" --branch main --commit-dirty=true) ||
  die "Deploy lỗi"

[ -n "$DOMAIN" ] || die "Deploy xong nhưng không đọc được tên miền, xem trong dashboard Cloudflare."
echo
echo "Link thiệp: https://$DOMAIN"
[ "$DOMAIN" = "$NAME.pages.dev" ] ||
  echo "CHÚ Ý: tên $NAME.pages.dev đã có người dùng, Cloudflare cấp link khác như trên."
