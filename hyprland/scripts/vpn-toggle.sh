#!/usr/bin/env bash
# Bật/tắt VPN lab qua NetworkManager (OpenVPN / WireGuard đã import vào nmcli).
# Đang có VPN active → tắt hết; chưa có → bật kết nối VPN đầu tiên (hoặc tên truyền vào $1).
# Không có profile nào → mở Cài đặt › Mạng (Thêm VPN: nhập tệp .conf / .ovpn).
active=$(nmcli -t -f NAME,TYPE con show --active | awk -F: '$2=="vpn"||$2=="wireguard"{print $1}')
if [ -n "$active" ]; then
  while read -r n; do nmcli con down id "$n"; done <<<"$active"
  exit 0
fi
name=${1:-$(nmcli -t -f NAME,TYPE con show | awk -F: '$2=="vpn"||$2=="wireguard"{print $1; exit}')}
if [ -z "$name" ]; then
  exec quickshell ipc call settings open network
fi
exec nmcli con up id "$name"
