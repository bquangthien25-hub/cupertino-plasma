#!/usr/bin/env bash
# Giai đoạn 1 — cài gói hệ thống (CẦN SUDO). Chạy trong terminal thật:
#   bash ~/.local/share/cupertino-plasma/hyprland/scripts/install-system-packages.sh
# Không gỡ/thay đổi GNOME. Hyprland tự đăng ký session tại
# /usr/share/wayland-sessions/hyprland.desktop.
set -euo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"

# shellcheck source=lib-dnf.sh
source "$DIR/scripts/lib-dnf.sh"

# COPR solopasha/hyprland đã ngừng (không có Fedora 45) -> dùng sdegler/hyprland
sudo dnf copr enable -y sdegler/hyprland || _dnf_warn "không bật được COPR sdegler/hyprland (mạng?)"

mapfile -t PKGS < <(grep -Ev '^\s*(#|$)' "$DIR/packages.txt" | sed 's/\s*#.*//')
# Một gói hỏng trong repo không làm hỏng cả lần cài; gói thiếu được cupertino-update cài lại sau.
# Chỉ dừng nếu thiếu thứ tối thiểu để đăng nhập được vào Hyprland.
CUPERTINO_REQUIRED="hyprland quickshell" dnf_install_safe "${PKGS[@]}"

# Không có polkit agent thì mọi hộp thoại mật khẩu (pkexec, Software Update…) im lặng thất bại.
# hyprpolkitagent cần hyprland-qt-support (COPR) — hay bị lỡ nhịp khi Fedora lên Qt mới →
# dự phòng bằng mate-polkit (GTK). autostart.lua tự chọn cái nào đang có.
if ! rpm -q hyprpolkitagent >/dev/null 2>&1; then
  _dnf_warn "Chưa có hyprpolkitagent — cài mate-polkit làm hộp thoại xác thực dự phòng"
  dnf_install_safe mate-polkit || true
fi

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
