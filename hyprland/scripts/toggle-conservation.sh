#!/usr/bin/env bash
# Bật/tắt giới hạn sạc ~80% (bảo vệ pin). Hỗ trợ:
#   - Lenovo IdeaPad/Legion: /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode (1/0)
#   - Chuẩn chung của kernel (ThinkPad, ASUS, Dell, Framework, Huawei…):
#     /sys/class/power_supply/BAT*/charge_control_end_threshold (80 = bật, 100 = tắt)
# Máy không hỗ trợ: in "unsupported" (ô trong Control Center tự ẩn).
# Dùng: toggle-conservation.sh [on|off|toggle|status]   (mặc định: toggle)
# Ghi sysfs cần quyền root → dùng pkexec (hộp thoại xác thực của polkit agent).
LIMIT=80

f=$(ls /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode 2>/dev/null | head -n1)
if [ -n "$f" ]; then
  on_val=1 off_val=0
  is_on() { [ "$1" = 1 ]; }
else
  f=$(ls /sys/class/power_supply/BAT*/charge_control_end_threshold 2>/dev/null | head -n1)
  [ -n "$f" ] || { echo "unsupported"; exit 1; }
  on_val=$LIMIT off_val=100
  is_on() { [ "$1" -le "$LIMIT" ] 2>/dev/null; }
fi

state() { is_on "$(cat "$f")" && echo on || echo off; }
cur=$(cat "$f")
case "${1:-toggle}" in
  status) state; exit 0 ;;
  on)     new=$on_val ;;
  off)    new=$off_val ;;
  toggle) is_on "$cur" && new=$off_val || new=$on_val ;;
  *)      echo "usage: $0 [on|off|toggle|status]"; exit 2 ;;
esac
{ is_on "$new" && is_on "$cur"; } || { ! is_on "$new" && ! is_on "$cur"; } && { state; exit 0; }
if [ -w "$f" ]; then echo "$new" > "$f"; else pkexec /usr/bin/tee "$f" <<<"$new" >/dev/null || exit 1; fi
state
