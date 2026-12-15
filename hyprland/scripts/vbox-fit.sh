#!/bin/sh
# Máy ảo VirtualBox mở ra phủ kín màn hình (conf/windowfx.lua) nhưng Windows/Linux trong máy ảo khôi phục
# độ phân giải lần trước khi Guest Additions khởi động xong — VirtualBox chỉ báo cỡ mới khi cửa sổ ĐỔI cỡ.
# Script đợi Guest Additions sẵn sàng (run level 3 = đã vào màn hình chính) rồi "nhích" cửa sổ 1px và
# trả lại, để VirtualBox gửi đúng cỡ cửa sổ cho máy ảo.
#   vbox-fit.sh <địa chỉ cửa sổ 0x…> <tên máy ảo>
addr=$1 vm=$2
case "$addr" in 0x*) ;; *) exit 1 ;; esac
[ -n "$vm" ] || exit 1
command -v VBoxManage >/dev/null || exit 0

i=0
while [ $i -lt 120 ]; do            # tối đa ~6 phút (máy ảo khởi động chậm)
    lvl=$(VBoxManage showvminfo "$vm" --machinereadable 2>/dev/null | sed -n 's/^GuestAdditionsRunLevel=//p')
    case "$lvl" in
        3) break ;;
        "") exit 0 ;;               # máy ảo đã tắt / không tìm thấy
    esac
    i=$((i + 1)); sleep 3
done
[ "$lvl" = 3 ] || exit 0
sleep 3                             # driver màn hình của máy ảo nhận cỡ sau khi đăng nhập xong

geo=$(hyprctl clients -j | python3 -c '
import json, sys
for c in json.load(sys.stdin):
    if c["address"] == sys.argv[1]:
        print(c["size"][0], c["size"][1])' "$addr") || exit 0
[ -n "$geo" ] || exit 0
set -- $geo
w=$1 h=$2
hyprctl eval "hl.dispatch(hl.dsp.window.resize({ x = $((w - 1)), y = $h, window = 'address:$addr' }))" >/dev/null
sleep 0.4
hyprctl eval "hl.dispatch(hl.dsp.window.resize({ x = $w, y = $h, window = 'address:$addr' }))" >/dev/null
