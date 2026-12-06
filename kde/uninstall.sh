#!/usr/bin/env bash
# kde/uninstall.sh — gỡ phần KDE của Cupertino Plasma, trả Plasma về giao diện Breeze mặc định.
# Không gỡ gói hệ thống và theme đã cài (MacTahoe, WhiteSur…); không đổi màn hình đăng nhập.
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
QDBUS=$(command -v qdbus-qt6 || command -v qdbus6 || command -v qdbus || true)

echo "==> Dừng Launchpad/System menu và Crystal Dock"
pkill -f "qs -p $HOME/.local/share/cupertino-plasma/kde/quickshell" 2>/dev/null
pkill -x crystal-dock 2>/dev/null

echo "==> Xoá file do Cupertino Plasma tạo"
rm -fv \
  "$CONFIG/autostart/cupertino-quickshell.desktop" \
  "$CONFIG/autostart/cupertino-firstrun.desktop" \
  "$CONFIG/autostart/crystal-dock.desktop" \
  "$CONFIG/systemd/user/cupertino-launchpad-toggle.service" \
  "$CONFIG/plasma-workspace/env/cupertino-ibus.sh" \
  "$HOME/.local/share/applications/cupertino-launchpad.desktop" \
  "$HOME/.local/share/applications/cupertino-system-menu.desktop" \
  "$HOME/.local/bin/cupertino-kde-apply"
rm -rfv "$HOME/.local/share/kwin/scripts/cupertino-gestures"
systemctl --user daemon-reload 2>/dev/null || true
rm -f "$CONFIG/cupertino-plasma/edition" "$HOME/.local/share/applications/cupertino-setup.desktop"

echo "==> Khôi phục cài đặt KWin/Plasma"
kwriteconfig6 --file kwinrc --group Plugins --key cupertino-gesturesEnabled --delete
kwriteconfig6 --file kwinrc --group Plugins --key magiclampEnabled --delete
kwriteconfig6 --file kwinrc --group Plugins --key squashEnabled --delete
kwriteconfig6 --file kwinrc --group TabBox --key LayoutName --delete
kwriteconfig6 --file kwinrc --group TabBoxAlternative --key LayoutName --delete
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft --delete
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight --delete
kwriteconfig6 --file kded6rc --group Module-gtkconfig --key autoload --delete
kwriteconfig6 --notify --file kwinrc --group Wayland --key InputMethod --delete
kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze

if [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* && -n "$QDBUS" ]]; then
  echo "==> Áp dụng lại Breeze Dark với bố cục mặc định của Plasma"
  plasma-apply-lookandfeel -a org.kde.breezedark.desktop --resetLayout
  $QDBUS org.kde.KWin /KWin reconfigure
else
  echo "Không ở phiên Plasma: vào System Settings → Colors & Themes → Global Theme → Breeze."
fi

# Phần Hyprland còn dùng đường dẫn cố định thì giữ lại
if [[ "$(readlink -f "$CONFIG/hypr" 2>/dev/null)" == "$REPO_ROOT"/* ]]; then
  echo "==> Giữ ~/.local/share/cupertino-plasma (phần Hyprland vẫn đang dùng)"
elif [[ -L "$HOME/.local/share/cupertino-plasma" ]]; then
  rm -f "$HOME/.local/share/cupertino-plasma" && echo "==> Đã xoá đường dẫn ~/.local/share/cupertino-plasma"
fi
echo "Xong. Đăng xuất rồi đăng nhập lại."
