#!/usr/bin/env bash
# Giao diện macOS cho phiên Hyprland — ĐỘC LẬP với GNOME.
#
# Trong Hyprland, GSETTINGS_BACKEND=keyfile (hypr/conf/env.lua) nên mọi app GTK/libadwaita
# và xdg-desktop-portal-gtk đọc/ghi GSettings vào ~/.config/glib-2.0/settings/keyfile —
# KHÔNG đụng dconf của GNOME. Script này (chạy mỗi lần Hyprland khởi động) ghi các giá trị
# macOS vào keyfile đó. Đổi giao diện: sửa biến dưới đây (và gtk-3.0/gtk-4.0/settings.ini).
set -u
export GSETTINGS_BACKEND=keyfile

THEMES_DIR="$HOME/.themes"
GTK_THEME_NAME=MacTahoe-Dark
[[ -d "$THEMES_DIR/$GTK_THEME_NAME" ]] || GTK_THEME_NAME=WhiteSur-Dark   # dự phòng
ICON_THEME=WhiteSur-dark
CURSOR_THEME=macOS
CURSOR_SIZE=24
FONT="Inter 11"
DOC_FONT="Inter 12"
MONO_FONT="JetBrainsMono Nerd Font 11"
BUTTONS="close,minimize,maximize:"

set_key() { gsettings set "$1" "$2" "$3" 2>/dev/null || echo "hypr-appearance: bỏ qua $1 $2" >&2; }
I=org.gnome.desktop.interface
set_key $I gtk-theme            "$GTK_THEME_NAME"
set_key $I icon-theme           "$ICON_THEME"
set_key $I cursor-theme         "$CURSOR_THEME"
set_key $I cursor-size          "$CURSOR_SIZE"
set_key $I font-name            "$FONT"
set_key $I document-font-name   "$DOC_FONT"
set_key $I monospace-font-name  "$MONO_FONT"
set_key $I color-scheme         prefer-dark
set_key $I enable-animations    true
set_key org.gnome.desktop.wm.preferences button-layout "$BUTTONS"
set_key org.gnome.desktop.wm.preferences titlebar-font "Inter Bold 11"

[[ "${1:-}" == "-v" ]] && { echo "keyfile: ${XDG_CONFIG_HOME:-$HOME/.config}/glib-2.0/settings/keyfile"; cat "${XDG_CONFIG_HOME:-$HOME/.config}/glib-2.0/settings/keyfile"; }
exit 0
