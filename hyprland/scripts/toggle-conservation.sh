#!/usr/bin/env bash
# Bật/tắt Conservation Mode (giới hạn sạc ~80%) của laptop Lenovo (ideapad_acpi). Máy khác: không hỗ trợ, ô trong Control Center tự mờ đi.
# Dùng: toggle-conservation.sh [on|off|toggle|status]   (mặc định: toggle)
# Ghi sysfs cần quyền root → dùng pkexec (hộp thoại hyprpolkitagent).
f=$(ls /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode 2>/dev/null | head -n1)
[ -n "$f" ] || { echo "unsupported"; exit 1; }
cur=$(cat "$f")
case "${1:-toggle}" in
  status) [ "$cur" = 1 ] && echo on || echo off; exit 0 ;;
  on)     new=1 ;;
  off)    new=0 ;;
  toggle) [ "$cur" = 1 ] && new=0 || new=1 ;;
  *)      echo "usage: $0 [on|off|toggle|status]"; exit 2 ;;
esac
[ "$new" = "$cur" ] && { [ "$cur" = 1 ] && echo on || echo off; exit 0; }
if [ -w "$f" ]; then echo "$new" > "$f"; else pkexec /usr/bin/tee "$f" <<<"$new" >/dev/null || exit 1; fi
[ "$(cat "$f")" = 1 ] && echo on || echo off
