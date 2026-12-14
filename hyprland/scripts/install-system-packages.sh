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
# --skip-broken: một gói lỗi phụ thuộc trong repo Fedora (vd fcitx5-qt6 chờ rebuild theo Qt mới)
# không được làm hỏng cả giao dịch; gói đó sẽ được cài ở lần chạy/cập nhật sau.
sudo dnf install -y --skip-unavailable --skip-broken "${PKGS[@]}"

# Fedora chỉ cho mỗi người dùng 128 inotify instance: desktop nhiều app (trình duyệt, VS Code,
# app GTK theo dõi file cấu hình…) dễ cạn, khi đó app GNOME báo "Unable to find default local
# file monitor type" rồi không mở được hoặc crash. Nâng lên 1024 (như VS Code khuyến nghị).
echo 'fs.inotify.max_user_instances = 1024' | sudo tee /etc/sysctl.d/90-cupertino-inotify.conf >/dev/null
sudo sysctl -q --system || true

# input-remapper chạy dưới dạng daemon hệ thống
sudo systemctl enable --now input-remapper.service || true

echo
echo "== Kiểm tra =="
for b in Hyprland hyprlock hypridle quickshell fcitx5 fuzzel satty input-remapper-control; do
  printf '%-24s %s\n' "$b" "$(command -v "$b" || echo 'THIẾU')"
done
ls -l /usr/share/wayland-sessions/
