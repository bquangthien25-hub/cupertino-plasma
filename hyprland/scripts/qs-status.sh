#!/usr/bin/env bash
# Quickshell: gom trạng thái hệ thống thành 1 dòng JSON (SysInfo.qml gọi 5 giây một lần).
# Chạy suốt ngày nên phải RẺ: đọc /sys bằng lệnh có sẵn của bash (read, glob), không bật
# chương trình con trừ nmcli. Bản cũ (tuned-adm, ls, cat, gpu-status.sh…) tốn ~0.3 s CPU
# mỗi lần ≈ 6% một nhân CPU liên tục.
shopt -s nullglob
rd() { local v=""; [[ -r $1 ]] && read -r v < "$1"; printf '%s' "$v"; }

# ── GPU rời NVIDIA (như scripts/gpu-status.sh, bản không tạo tiến trình) ──
gpu=none
for d in /sys/bus/pci/devices/*; do
  [[ $(rd "$d/vendor") == 0x10de && $(rd "$d/class") == 0x03* ]] || continue
  case "$(rd "$d/power_state")" in D3cold) gpu=off ;; D3hot) gpu=idle ;; *) gpu=on ;; esac
  break
done
if [[ $gpu == none ]]; then
  # có driver NVIDIA mà card không có trên bus → đã cô lập/tắt. modinfo chỉ chạy một lần mỗi
  # lần khởi động máy (kết quả lưu trong thư mục runtime).
  cache="${XDG_RUNTIME_DIR:-/tmp}/cupertino-nvidia-driver"
  [[ -f $cache ]] || { modinfo -n nvidia >/dev/null 2>&1 && echo 1 > "$cache" || echo 0 > "$cache"; }
  [[ $(rd "$cache") == 1 ]] && gpu=off
fi

# ── VPN (tun/wg/tap/ppp): chỉ gọi ip khi có giao diện như vậy ──
vpn_if=""; vpn_ip=""
for n in /sys/class/net/{tun,wg,tap,ppp}*; do
  vpn_if=${n##*/}
  read -r _ _ addr _ < <(ip -4 -br addr show dev "$vpn_if" 2>/dev/null)
  vpn_ip=${addr%%/*}
  break
done

# ── Chế độ năng lượng (tuned-ppd của Fedora ghi hồ sơ đang dùng ra file) ──
tuned=$(rd /etc/tuned/active_profile)

# ── Giới hạn sạc: 1 = bật, 0 = tắt, -1 = máy không hỗ trợ (như toggle-conservation.sh) ──
cm=-1
f=(/sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode)
if ((${#f[@]})); then
  [[ $(rd "${f[0]}") == 1 ]] && cm=1 || cm=0
else
  f=(/sys/class/power_supply/BAT*/charge_control_end_threshold)
  if ((${#f[@]})); then v=$(rd "${f[0]}"); [[ $v =~ ^[0-9]+$ ]] && ((v <= 80)) && cm=1 || cm=0; fi
fi

# ── Độ sáng màn hình ──
bright=-1
bl=(/sys/class/backlight/*)
if ((${#bl[@]})); then
  cur=$(rd "${bl[0]}/brightness") max=$(rd "${bl[0]}/max_brightness")
  [[ $cur =~ ^[0-9]+$ && $max =~ ^[1-9][0-9]*$ ]] && bright=$((cur * 100 / max))
fi

# ── Mạng: một lần nmcli cho trạng thái thiết bị, một lần cho Wi-Fi đang nối ──
wifi_on=false; ssid=""; wsig=0; eth=false; wifi_dev=false
while IFS=: read -r type state; do
  [[ $type == ethernet && $state == connected ]] && eth=true
  [[ $type == wifi ]] && { wifi_dev=true; [[ $state != unavailable ]] && wifi_on=true; }
done < <(nmcli -t -f TYPE,STATE dev 2>/dev/null)
if $wifi_on; then
  IFS=: read -r ssid wsig < <(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list --rescan no 2>/dev/null | sed -n 's/^yes://p')
fi
# máy không có card Wi-Fi: vẫn báo theo radio (như trước) để Control Center hiện đúng
$wifi_dev || [[ $(nmcli -t radio wifi 2>/dev/null) != enabled ]] || wifi_on=true

esc() { local s=${1//\\/\\\\}; printf '%s' "${s//\"/\\\"}"; }
printf '{"gpu":"%s","vpnIf":"%s","vpnIp":"%s","tuned":"%s","conservation":%s,"brightness":%s,"wifiOn":%s,"ssid":"%s","wifiSignal":%s,"ethernet":%s}\n' \
  "$gpu" "$vpn_if" "$vpn_ip" "$(esc "$tuned")" "$cm" "$bright" "$wifi_on" "$(esc "$ssid")" "${wsig:-0}" "$eth"
