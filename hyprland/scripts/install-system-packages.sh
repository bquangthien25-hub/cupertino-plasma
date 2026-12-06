#!/usr/bin/env bash
# Giai đoạn 1 — cài gói hệ thống (CẦN SUDO). Chạy trong terminal thật:
#   bash ~/.local/share/cupertino-plasma/hyprland/scripts/install-system-packages.sh
# Không gỡ/thay đổi GNOME. Hyprland tự đăng ký session tại
# /usr/share/wayland-sessions/hyprland.desktop.
set -euo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"

# COPR solopasha/hyprland đã ngừng (không có Fedora 45) -> dùng sdegler/hyprland
sudo dnf copr enable -y sdegler/hyprland

mapfile -t PKGS < <(grep -Ev '^\s*(#|$)' "$DIR/packages.txt")
sudo dnf install -y --skip-unavailable "${PKGS[@]}"

# input-remapper chạy dưới dạng daemon hệ thống
sudo systemctl enable --now input-remapper.service || true

echo
echo "== Kiểm tra =="
for b in Hyprland hyprlock hypridle quickshell fcitx5 fuzzel satty input-remapper-control; do
  printf '%-24s %s\n' "$b" "$(command -v "$b" || echo 'THIẾU')"
done
ls -l /usr/share/wayland-sessions/
