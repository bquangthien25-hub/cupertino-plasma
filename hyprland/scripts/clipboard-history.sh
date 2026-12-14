#!/usr/bin/env bash
# Super+V: lịch sử clipboard. Ưu tiên bảng Clipboard của Quickshell (components/ClipboardPanel.qml);
# Quickshell chưa chạy thì dùng fuzzel.
quickshell ipc call clipboard toggle >/dev/null 2>&1 && exit 0
set -euo pipefail
sel="$(cliphist list | fuzzel --dmenu --prompt '󰅌  ' --placeholder 'Lịch sử clipboard' --width 60)" || exit 0
printf '%s' "$sel" | cliphist decode | wl-copy
