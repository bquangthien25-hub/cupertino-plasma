#!/bin/sh
# greetd chạy file này làm greeter (xem /etc/greetd/config.toml do scripts/greeter.sh install ghi).
# Một Hyprland tối giản (greeter/hyprland.lua) chỉ chạy Quickshell: đúng scale HiDPI, mỗi màn hình
# một lớp phủ. (Trước dùng cage -m last: cage 0.3.1 crash khi tắt → hiện chữ lỗi + rơi về agreety.)
dir="$(dirname "$(readlink -f "$0")")"
mark="${XDG_RUNTIME_DIR:-/tmp}/cupertino-greeter.launched"
rm -f "$mark"
export XCURSOR_THEME=Adwaita XCURSOR_SIZE=24
# kiểu bàn phím của hệ thống (localectl) cho ô mật khẩu — greeter/hyprland.lua đọc biến này
layout="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: *//p')"
export XKB_DEFAULT_LAYOUT="${layout:-us}"
# Log của Hyprland/Quickshell vào journal (journalctl -t cupertino-greeter), không in ra tty
start-hyprland -- -c "$dir/hyprland.lua" 2>&1 | systemd-cat -t cupertino-greeter
[ -e "$mark" ] && { rm -f "$mark"; exit 0; }
# Không đăng nhập được qua greeter (thiếu gói, lỗi GPU, QML hỏng…) → đăng nhập dạng chữ thay vì màn hình đen
exec agreety --cmd start-hyprland
