#!/usr/bin/env bash
# Mở GNOME Settings đầy đủ trong Hyprland. gnome-control-center ẩn các mục
# Wi-Fi/Bluetooth/Power/Displays khi XDG_CURRENT_DESKTOP không phải GNOME.
#   settings.sh            trang chính
#   settings.sh wifi       mở thẳng một mục: wifi | bluetooth | network | power | display | sound …
export XDG_CURRENT_DESKTOP=GNOME
exec gnome-control-center "$@"
