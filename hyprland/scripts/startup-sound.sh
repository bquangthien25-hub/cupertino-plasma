#!/usr/bin/env bash
# Tiếng khởi động khi đăng nhập Hyprland (hypr/conf/autostart.lua gọi một lần mỗi phiên).
# Tắt trong Cài đặt → Âm thanh ("startupSound": "off" trong ~/.config/cupertino-plasma/shell.json).
#   startup-sound.sh          phát (chờ PipeWire sẵn sàng, tối đa ~10 giây)
#   startup-sound.sh --now    phát ngay (nút "Nghe thử" trong Cài đặt)
DIR="$(cd "$(dirname "$0")/.." && pwd)"
SND="$DIR/sounds/startup.oga"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/cupertino-plasma/shell.json"
[[ -f "$SND" ]] || exit 0
if [[ "${1:-}" != --now ]]; then
  grep -qs '"startupSound"[[:space:]]*:[[:space:]]*"off"' "$CONF" && exit 0
  # PipeWire / WirePlumber khởi động cùng phiên: chờ có loa mặc định
  for _ in $(seq 1 40); do
    wpctl inspect @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1 && break
    sleep 0.25
  done
  sleep 0.4
fi
if command -v pw-play >/dev/null; then exec pw-play --volume 0.6 "$SND"
elif command -v paplay >/dev/null; then exec paplay "$SND"
elif command -v canberra-gtk-play >/dev/null; then exec canberra-gtk-play -f "$SND"
fi
