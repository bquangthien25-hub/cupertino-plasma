#!/usr/bin/env bash
# Trạng thái GPU rời NVIDIA (laptop hybrid). Máy không có dGPU NVIDIA: báo "off".
# In ra 1 từ:  off    = không thấy trên bus PCI hoặc đang D3cold (tốt cho pin/nhiệt)
#              idle   = D3hot (ngủ nhưng chưa cắt điện)
#              on     = D0 (đang thức — có tiến trình đánh thức dGPU)
# Tham số -v: in thêm chi tiết (địa chỉ PCI, runtime_status, tiến trình dùng /dev/nvidia*).
verbose=0; [ "$1" = "-v" ] && verbose=1
dev=""
for d in /sys/bus/pci/devices/*; do
  [ "$(cat "$d/vendor" 2>/dev/null)" = "0x10de" ] || continue
  case "$(cat "$d/class" 2>/dev/null)" in 0x03*) dev="$d"; break ;; esac
done
if [ -z "$dev" ]; then
  echo off
  [ $verbose = 1 ] && echo "NVIDIA dGPU không có trên bus PCI (đã cô lập / tắt trong BIOS)."
  exit 0
fi
ps=$(cat "$dev/power_state" 2>/dev/null || echo unknown)
case "$ps" in
  D3cold) echo off ;;
  D3hot)  echo idle ;;
  *)      echo on ;;
esac
if [ $verbose = 1 ]; then
  echo "PCI: ${dev##*/}  power_state=$ps  runtime_status=$(cat "$dev/power/runtime_status" 2>/dev/null)"
  command -v fuser >/dev/null && fuser -v /dev/nvidia* 2>&1 | tail -n +2
fi
