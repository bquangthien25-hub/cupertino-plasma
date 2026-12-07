#!/usr/bin/env bash
# Mở tệp / thư mục rồi đưa cửa sổ của app lên trước, như macOS.
#   open-front.sh [--class CLASS] -- LỆNH [THAM SỐ…]
# App đang chạy sẵn (Finder, Text Editor, ONLYOFFICE…) mở tệp ngay trong cửa sổ cũ, nhưng Wayland
# chặn app tự giành focus → cửa sổ đó nằm sau, trông như "bấm không ăn". Script này chạy LỆNH, theo dõi
# cửa sổ mới xuất hiện hoặc cửa sổ đổi tiêu đề (vừa mở tệp/thư mục khác) trong ~2 giây và focus nó.
# Hết giờ mà không thấy đổi gì: focus cửa sổ gần nhất của CLASS (vd. Finder đã ở đúng thư mục).
set -u
cls=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --class) cls="${2:-}"; shift 2 ;;
    --) shift; break ;;
    *) break ;;
  esac
done
[[ $# -ge 1 ]] || { echo "dùng: open-front.sh [--class CLASS] -- LỆNH…" >&2; exit 2; }
command -v hyprctl >/dev/null && command -v jq >/dev/null || exec "$@"

snap() { hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.workspace.id > 0) | "\(.address)\t\(.class)\t\(.title)"'; }
before=$(snap)
setsid -f "$@" >/dev/null 2>&1 < /dev/null
focus() { hyprctl eval "cupertino_focus(\"$1\")" >/dev/null 2>&1; }

for _ in $(seq 1 20); do
  sleep 0.1
  now=$(snap)
  # cửa sổ mới, hoặc cửa sổ cũ đổi tiêu đề
  addr=$(comm -13 <(sort <<<"$before") <(sort <<<"$now") | head -1 | cut -f1)
  if [[ "$addr" =~ ^0x[0-9a-fA-F]+$ ]]; then
    sleep 0.05; focus "$addr"; exit 0
  fi
done
if [[ -n "$cls" ]]; then
  addr=$(hyprctl clients -j | jq -r --arg c "$cls" '[.[] | select(.class == $c and .workspace.id > 0)] | sort_by(.focusHistoryID) | .[0].address // empty')
  [[ "$addr" =~ ^0x[0-9a-fA-F]+$ ]] && focus "$addr"
fi
exit 0
