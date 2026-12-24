#!/bin/sh
# Đổi nhanh tài khoản Cloudflare cho wrangler.
#   sh wr.sh save <tên>   lưu phiên đang đăng nhập (sau khi wrangler login)
#   sh wr.sh use  <tên>   chuyển sang tài khoản đã lưu
#   sh wr.sh list
# Phiên lưu ở ~/.wrangler-accounts (ngoài repo, không bị commit).
CFG="$APPDATA/xdg.config/.wrangler/config/default.toml"
DIR=$HOME/.wrangler-accounts
mkdir -p "$DIR"
case $1 in
  save) cp "$CFG" "$DIR/$2.toml" && echo "$2" > "$DIR/$2.toml.tmp" && rm "$DIR/$2.toml.tmp" && echo "$2" > "$DIR/.current" && echo "Đã lưu $2" ;;
  use)  [ -f "$DIR/$2.toml" ] || { echo "Chưa lưu $2"; exit 1; }
        # cất lại phiên đang dùng (token đã được wrangler làm mới) trước khi đổi
        [ -f "$DIR/.current" ] && cp "$CFG" "$DIR/$(cat "$DIR/.current").toml"
        cp "$DIR/$2.toml" "$CFG" && echo "$2" > "$DIR/.current" && wrangler whoami 2>&1 | grep -i "email" ;;
  list) ls "$DIR" | sed 's/\.toml$//' ;;
  *) sed -n 2,6p "$0" ;;
esac
