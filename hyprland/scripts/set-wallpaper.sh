#!/usr/bin/env bash
# Đổi hình nền cho cả Desktop (hyprpaper) và màn hình khoá (hyprlock).
#   set-wallpaper.sh <ảnh>      ảnh png/jpg/webp/jxl
set -euo pipefail
img="$(realpath -e "${1:?Cách dùng: set-wallpaper.sh <ảnh>}")"
conf="$(dirname "$(realpath "$0")")/../hypr/wallpaper.conf"
sed -i "s|^\$wallpaper = .*|\$wallpaper = $img|" "$conf"
# Áp dụng ngay nếu đang trong Hyprland
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  pkill -x hyprpaper || true
  setsid -f hyprpaper >/dev/null 2>&1
fi
echo "Hình nền: $img"
