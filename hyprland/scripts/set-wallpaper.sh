#!/usr/bin/env bash
# Đổi hình nền cho cả Desktop (hyprpaper) và màn hình khoá (hyprlock).
#   set-wallpaper.sh <ảnh>      ảnh png/jpg/webp/jxl
#   set-wallpaper.sh <video>    mp4/webm/mkv/mov: hình nền động (Quickshell LiveWallpaper phát video);
#                               khung hình đầu (ffmpeg) làm ảnh cho hyprpaper và màn hình khoá
set -euo pipefail
img="$(realpath -e "${1:?Cách dùng: set-wallpaper.sh <ảnh|video>}")"
video=""
case "${img,,}" in
  *.mp4|*.webm|*.mkv|*.mov|*.m4v)
    video=$img
    command -v ffmpeg >/dev/null || { echo "Cần ffmpeg để dùng video làm hình nền" >&2; exit 1; }
    poster="$HOME/.cache/cupertino-plasma/wallpaper-poster-$(basename "${video%.*}").jpg"
    mkdir -p "$(dirname "$poster")"
    rm -f "$HOME"/.cache/cupertino-plasma/wallpaper-poster-*.jpg
    ffmpeg -loglevel error -y -ss 0 -i "$video" -frames:v 1 -q:v 2 "$poster"
    img=$poster ;;
esac
# Ghi vào file của người dùng (không sửa file trong repo → git pull không bị xung đột)
conf="$HOME/.config/cupertino-plasma/wallpaper.conf"
mkdir -p "$(dirname "$conf")"
{
  printf '# Hình nền hiện tại (System Settings → Hình nền / set-wallpaper.sh ghi file này)\n$wallpaper = %s\n' "$img"
  if [ -n "$video" ]; then printf '# Hình nền động (components/LiveWallpaper.qml)\n$wallpaper_video = %s\n' "$video"; fi
} > "$conf"
# Áp dụng ngay nếu đang trong Hyprland
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  pkill -x hyprpaper || true
  setsid -f hyprpaper >/dev/null 2>&1
fi
# Màn hình đăng nhập Cupertino (nếu đã cài) dùng cùng hình nền
setsid -f "$(dirname "$(readlink -f "$0")")/greeter.sh" sync -q >/dev/null 2>&1 || true
echo "Hình nền: ${video:-$img}"
