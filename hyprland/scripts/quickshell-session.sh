#!/usr/bin/env bash
# Chạy Quickshell (Menu Bar, Dock, Spotlight…) cho phiên Hyprland và tự chạy lại khi nó crash.
# hypr/conf/autostart.lua gọi script này lúc đăng nhập.
#
# Quickshell có thể crash khi nhiều cửa sổ đóng/mở cùng lúc trong lúc đang chụp hình cửa sổ (Alt+Tab,
# Mission Control…). Trước đây crash là mất Menu Bar và Dock tới lần đăng nhập sau; giờ chạy lại sau 1 giây.
#   • thoát có chủ ý (qs kill, Ctrl+C, SIGTERM — mã 0/130/143): không chạy lại
#   • phiên Hyprland đã kết thúc (đăng xuất): không chạy lại
#   • crash liên tục ngay khi vừa mở (5 lần, mỗi lần < 15 s): dừng và báo, tránh vòng lặp vô tận
# Nhật ký: ~/.local/state/cupertino-plasma/quickshell.log
# (Ý tưởng theo macshell-start của MacShell — https://github.com/0-ss/MacShell, MIT.)
set -u

[[ -f "$HOME/.config/quickshell/shell.qml" ]] || exit 0

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/cupertino-plasma"
LOG="$STATE/quickshell.log"
mkdir -p "$STATE"
# giữ nhật ký gọn: quá 1 MB thì chỉ giữ phần cuối
[[ -f $LOG && $(stat -c %s "$LOG") -gt 1048576 ]] && tail -c 262144 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }

# mỗi phiên chỉ một bản script này
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/cupertino-quickshell.lock"
flock -n 9 || exit 0

# daemon thông báo khác (dunst, mako, swaync) giành tên org.freedesktop.Notifications của Quickshell
# → banner và Trung tâm thông báo của MacLand trống. Chỉ tắt tiến trình của người dùng này.
for d in dunst mako swaync; do pkill -u "$(id -u)" -x "$d" 2>/dev/null && log "đã tắt $d (giành thông báo)"; done

fast=0
while :; do
  start=$(date +%s)
  log "chạy quickshell"
  quickshell --no-duplicate 9>&- 2>>"$LOG"
  rc=$?
  now=$(date +%s)
  case $rc in 0|130|143) log "quickshell dừng có chủ ý (mã $rc)"; exit 0 ;; esac
  hyprctl version >/dev/null 2>&1 || { log "phiên Hyprland đã kết thúc"; exit 0; }

  log "quickshell crash (mã $rc) sau $((now - start)) s — chạy lại"
  if ((now - start < 15)); then fast=$((fast + 1)); else fast=0; fi
  if ((fast >= 5)); then
    log "crash liên tục ngay khi mở — dừng"
    . "$(dirname "$(readlink -f "$0")")/lib-lang.sh"
    notify-send -u critical -a "MacLand" "$(t "The Menu Bar and Dock can’t start" "Menu Bar và Dock không chạy được")" \
      "$(t "Quickshell keeps crashing. Log: " "Quickshell crash liên tục. Xem nhật ký: ")$LOG" 2>/dev/null || true
    exit 1
  fi
  sleep 1
done
