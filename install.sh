#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  Cupertino Plasma — bộ cài chung
#
#  ./install.sh kde       [tuỳ chọn]   KDE Plasma 6 (theme, dock, Launchpad, cử chỉ…)
#  ./install.sh hyprland  [tuỳ chọn]   Phiên Hyprland + Quickshell riêng
#  ./install.sh all       [tuỳ chọn]   Cả hai
#
#  Tuỳ chọn thường dùng (cài lần đầu trên Fedora: dùng --all):
#    --all             cài gói hệ thống (sudo dnf) + theme/icon/cursor/font
#    --packages        chỉ cài gói hệ thống
#    --themes          chỉ cài theme/icon/cursor/font (cấp user, không cần sudo)
#    --login-manager   (kde) đổi màn hình đăng nhập sang Plasma Login Manager
#    --no-apply        (kde) chỉ cài file, chưa áp dụng giao diện
#    --dry-run         (hyprland) chỉ in ra những gì sẽ làm
#
#  Ví dụ:  ./install.sh kde --all
#  Gỡ phần KDE:  ./kde/uninstall.sh
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
ROOT="$(cd "$(dirname "$(realpath "$0")")" && pwd)"

usage() { sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; }
[[ $# -ge 1 ]] || { usage; exit 2; }
[[ $EUID -eq 0 ]] && { echo "Đừng chạy bằng root/sudo. Chạy: ./install.sh $*" >&2; exit 1; }

component="$1"; shift
kde_args=() hypr_args=()
for a in "$@"; do
  case "$a" in
    --login-manager|--no-apply) kde_args+=("$a") ;;
    --dry-run|-n)               hypr_args+=("$a") ;;
    --all|--packages|--themes)  kde_args+=("$a"); hypr_args+=("$a") ;;
    -h|--help)                  usage; exit 0 ;;
    *) echo "Tuỳ chọn không hợp lệ: $a" >&2; usage; exit 2 ;;
  esac
done

case "$component" in
  kde)      bash "$ROOT/kde/install.sh" "${kde_args[@]}" ;;
  hyprland) bash "$ROOT/hyprland/install.sh" "${hypr_args[@]}" ;;
  all)
    # Phần Hyprland trước (link GTK settings.ini), rồi KDE (thấy symlink thì giữ nguyên).
    # Các bước cài theme bỏ qua thứ đã có, nên chạy hai lần không sao.
    bash "$ROOT/hyprland/install.sh" "${hypr_args[@]}"; r1=$?
    bash "$ROOT/kde/install.sh" "${kde_args[@]}"; r2=$?
    exit $(( r1 || r2 ))
    ;;
  -h|--help) usage ;;
  *) echo "Thành phần không hợp lệ: $component (kde | hyprland | all)" >&2; usage; exit 2 ;;
esac
