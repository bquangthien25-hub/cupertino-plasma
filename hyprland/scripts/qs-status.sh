#!/usr/bin/env bash
# Quickshell: gom trạng thái hệ thống thành 1 dòng JSON (gọi định kỳ ~5s, rẻ).
here=$(dirname "$(readlink -f "$0")")
gpu=$("$here/gpu-status.sh")

# IP VPN lab: tun*/wg*/tap* (bỏ qua tailscale & vmnet).
vpn_if=""; vpn_ip=""
while read -r ifc _ addr _; do
  case "$ifc" in tun*|wg*|tap*|ppp*) vpn_if=$ifc; vpn_ip=${addr%%/*}; break ;; esac
done < <(ip -4 -br addr show 2>/dev/null)

tuned=$(tuned-adm active 2>/dev/null | sed -n 's/^Current active profile: //p')

# Giới hạn sạc: 1 = bật, 0 = tắt, -1 = máy không hỗ trợ (xem toggle-conservation.sh)
case "$("$here/toggle-conservation.sh" status 2>/dev/null)" in
  on) cm=1 ;; off) cm=0 ;; *) cm=-1 ;;
esac

bl=$(ls -d /sys/class/backlight/* 2>/dev/null | head -n1)
bright=-1
[ -n "$bl" ] && bright=$(( $(cat "$bl/brightness") * 100 / $(cat "$bl/max_brightness") ))

wifi_on=false; ssid=""; wsig=0
[ "$(nmcli -t radio wifi 2>/dev/null)" = "enabled" ] && wifi_on=true
IFS=: read -r ssid wsig < <(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list --rescan no 2>/dev/null | sed -n 's/^yes://p' | head -n1)
eth=false; nmcli -t -f TYPE,STATE dev 2>/dev/null | grep -q '^ethernet:connected$' && eth=true

esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
printf '{"gpu":"%s","vpnIf":"%s","vpnIp":"%s","tuned":"%s","conservation":%s,"brightness":%s,"wifiOn":%s,"ssid":"%s","wifiSignal":%s,"ethernet":%s}\n' \
  "$gpu" "$vpn_if" "$vpn_ip" "$(esc "$tuned")" "$cm" "$bright" "$wifi_on" "$(esc "$ssid")" "${wsig:-0}" "$eth"
