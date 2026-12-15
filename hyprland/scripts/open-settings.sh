#!/bin/sh
# Lối tắt "Cài đặt" (applications/org.gnome.Settings.desktop): trong phiên MacLand mở System Settings
# của Quickshell; không có Quickshell (đang ở phiên GNOME) thì mở GNOME Settings như bình thường.
quickshell ipc call settings open "" 2>/dev/null && exit 0
exec gnome-control-center "$@"
