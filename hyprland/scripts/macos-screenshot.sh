#!/usr/bin/env bash
# Chụp màn hình kiểu macOS:
#   full      — Cmd+Shift+3: toàn màn hình (màn hình đang focus)
#   region    — Cmd+Shift+4: kéo chọn vùng
#   annotate  — Cmd+Shift+5: chọn vùng rồi mở satty để chú thích
# Ảnh lưu vào ~/Pictures/Screenshots và đồng thời copy vào clipboard.
set -euo pipefail

mode="${1:-region}"
dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$dir"
file="$dir/Screenshot $(date '+%Y-%m-%d at %H.%M.%S').png"

notify() { command -v notify-send >/dev/null && notify-send -a Screenshot -i "$file" "$1" "$2" || true; }

case "$mode" in
  full)
    output="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
    grim -o "$output" "$file"
    ;;
  region)
    geom="$(slurp -d -b '#00000055' -c '#ffffffcc' -w 1)" || exit 0   # Esc = huỷ
    grim -g "$geom" "$file"
    ;;
  annotate)
    geom="$(slurp -d -b '#00000055' -c '#ffffffcc' -w 1)" || exit 0
    grim -g "$geom" - | satty --filename - --output-filename "$file" \
        --early-exit --copy-command wl-copy --init-tool arrow
    [ -f "$file" ] && notify "Đã lưu ảnh chú thích" "$file"
    exit 0
    ;;
  *)
    echo "Usage: $0 {full|region|annotate}" >&2; exit 2 ;;
esac

wl-copy --type image/png < "$file"
# Âm thanh chụp kiểu macOS nếu có
command -v canberra-gtk-play >/dev/null && canberra-gtk-play -i screen-capture >/dev/null 2>&1 &
notify "Đã chụp màn hình" "$(basename "$file") — đã copy vào clipboard"
