#!/usr/bin/env bash
# Chụp màn hình kiểu macOS:
#   full      — Cmd+Shift+3: toàn màn hình (màn hình đang focus)
#   region    — Cmd+Shift+4: kéo chọn vùng
#   annotate  — chọn vùng rồi mở satty để chú thích (Ctrl+Shift+Print)
# Ảnh lưu vào ~/Pictures/Screenshots và đồng thời copy vào clipboard. Chụp xong KHÔNG mở cửa sổ nào;
# muốn vẽ chú thích thì bấm nút "Chú thích" trên thông báo.
set -euo pipefail
. "$(dirname "$(readlink -f "$0")")/lib-lang.sh"

mode="${1:-region}"
pics="$(xdg-user-dir PICTURES 2>/dev/null)"; [[ -n "$pics" && "$pics" != "$HOME" ]] || pics="$HOME/Pictures"
dir="$pics/Screenshots"   # theo thư mục Ảnh của hệ thống (có máy đặt tên "Ảnh", "Bilder"…)
mkdir -p "$dir"
file="$dir/Screenshot $(date '+%Y-%m-%d at %H.%M.%S').png"

notify() { command -v notify-send >/dev/null && notify-send -a Screenshot -i "$file" -h "string:image-path:file://$file" "$1" "$2" || true; }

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
    [ -f "$file" ] && notify "$(t "Annotated screenshot saved" "Đã lưu ảnh chú thích")" "$file"
    exit 0
    ;;
  *)
    echo "Usage: $0 {full|region|annotate}" >&2; exit 2 ;;
esac

wl-copy --type image/png < "$file"
# Âm thanh chụp kiểu macOS nếu có
command -v canberra-gtk-play >/dev/null && canberra-gtk-play -i screen-capture >/dev/null 2>&1 &
# Thông báo có nút "Chú thích": chỉ mở satty khi người dùng bấm (chạy nền, không chặn phím tắt)
if command -v notify-send >/dev/null; then
  (
    act=$(timeout 120 notify-send -a Screenshot -i "$file" -A edit="$(t "Annotate" "Chú thích")" \
          "$(t "Screenshot taken" "Đã chụp màn hình")" "$(basename "$file") — $(t "copied to the clipboard" "đã copy vào clipboard")" 2>/dev/null) || true
    if [ "$act" = edit ] && command -v satty >/dev/null; then
      satty --filename "$file" --output-filename "$file" --early-exit --copy-command wl-copy --init-tool arrow
    fi
  ) >/dev/null 2>&1 &
  disown
fi
