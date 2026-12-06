#!/usr/bin/env bash
# Cmd+Shift+V: chọn lại một mục trong lịch sử clipboard (cliphist + fuzzel).
set -euo pipefail
sel="$(cliphist list | fuzzel --dmenu --prompt '󰅌  ' --placeholder 'Lịch sử clipboard' --width 60)" || exit 0
printf '%s' "$sel" | cliphist decode | wl-copy
