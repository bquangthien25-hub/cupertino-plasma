#!/usr/bin/env bash
# Kết nối Wi-Fi có mật khẩu mà KHÔNG để mật khẩu xuất hiện trong danh sách tiến trình.
#   printf '%s\n' "$MAT_KHAU" | wifi-connect.sh <ssid> [hidden] [sae]
# (`nmcli dev wifi connect … password X` để lộ X trong /proc/<pid>/cmdline cho mọi người dùng
#  trên máy đọc được.) Ở đây: tạo hồ sơ không có mật khẩu → ghi mật khẩu qua stdin của
#  `nmcli con edit` → bật kết nối. Sai mật khẩu: xoá hồ sơ vừa tạo để lần sau nhập lại.
set -u
ssid="${1:-}"; hidden="${2:-}"; km="wpa-psk"
[[ "${3:-}" == sae ]] && km="sae"
[[ -n "$ssid" ]] || { echo "thiếu SSID" >&2; exit 2; }
IFS= read -r pw || true
[[ -n "$pw" ]] || { echo "thiếu mật khẩu" >&2; exit 2; }
[[ "$pw" == *$'\n'* || "$pw" == *$'\r'* ]] && { echo "mật khẩu không hợp lệ" >&2; exit 2; }

created=0
if ! nmcli -g NAME con show | grep -Fxq -- "$ssid"; then
  args=(con add type wifi con-name "$ssid" ssid "$ssid" wifi-sec.key-mgmt "$km")
  [[ "$hidden" == hidden ]] && args+=(802-11-wireless.hidden yes)
  nmcli "${args[@]}" >/dev/null || exit 1
  created=1
else
  nmcli con modify id "$ssid" wifi-sec.key-mgmt "$km" >/dev/null 2>&1 || true
fi

# mật khẩu đi qua stdin, không qua tham số dòng lệnh
if ! printf 'set 802-11-wireless-security.psk %s\nsave persistent\nquit\n' "$pw" \
     | nmcli con edit id "$ssid" >/dev/null 2>&1; then
  ((created)) && nmcli con delete id "$ssid" >/dev/null 2>&1
  echo "không lưu được mật khẩu" >&2; exit 1
fi
unset pw

if ! out=$(nmcli -w 25 con up id "$ssid" 2>&1); then
  ((created)) && nmcli con delete id "$ssid" >/dev/null 2>&1
  echo "$out" | tail -1 >&2
  exit 1
fi
