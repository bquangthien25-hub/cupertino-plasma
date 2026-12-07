#!/usr/bin/env bash
# Đổi hình nền cho cả Desktop (hyprpaper) và màn hình khoá (hyprlock).
#   set-wallpaper.sh <ảnh>      ảnh png/jpg/webp/jxl
set -euo pipefail
img="$(realpath -e "${1:?Cách dùng: set-wallpaper.sh <ảnh>}")"
# Ghi vào file của người dùng (không sửa file trong repo → git pull không bị xung đột)
conf="$HOME/.config/cupertino-plasma/wallpaper.conf"
mkdir -p "$(dirname "$conf")"
printf '# Hình nền hiện tại (System Settings → Hình nền / set-wallpaper.sh ghi file này)\n$wallpaper = %s\n' "$img" > "$conf"
# Áp dụng ngay nếu đang trong Hyprland
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  pkill -x hyprpaper || true
  setsid -f hyprpaper >/dev/null 2>&1
fi
# Màn hình đăng nhập Cupertino (nếu đã cài) dùng cùng hình nền
setsid -f "$(dirname "$(readlink -f "$0")")/greeter.sh" sync -q >/dev/null 2>&1 || true
echo "Hình nền: $img"
