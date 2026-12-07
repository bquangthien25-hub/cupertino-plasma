#!/bin/sh
# greetd chạy file này làm greeter (xem /etc/greetd/config.toml do scripts/greeter.sh install ghi).
# cage: kiosk Wayland, -s cho phép Ctrl+Alt+F<n>, -d bỏ viền cửa sổ, -m last chỉ dùng màn hình cắm sau cùng.
dir="$(dirname "$(readlink -f "$0")")"
export XCURSOR_THEME="${XCURSOR_THEME:-Adwaita}" XCURSOR_SIZE="${XCURSOR_SIZE:-24}"
export QT_QPA_PLATFORM=wayland QT_WAYLAND_DISABLE_WINDOWDECORATION=1
cage -s -d -m last -- quickshell --no-duplicate -p "$dir" && exit 0
# Greeter lỗi (thiếu gói, QML hỏng…) → đăng nhập dạng chữ thay vì màn hình đen
exec agreety --cmd start-hyprland
