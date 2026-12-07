#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  Cupertino Plasma — bộ cài chung. Chọn MỘT bản.
#  (Thích giao diện hơn dòng lệnh? Chạy ./setup.sh — trình cài đặt có cửa sổ, làm đúng các việc dưới.)
#
#  ./install.sh                         hỏi bạn muốn cài bản nào
#  ./install.sh kde       [tuỳ chọn]    KDE Plasma 6 (ổn định)
#  ./install.sh hyprland  [tuỳ chọn]    Phiên Hyprland + shell Quickshell riêng (beta)
#  ./install.sh status                  bản nào đang cài, repo ở đâu, phiên bản
#  ./install.sh update                  git pull rồi cài lại bản đang dùng (không đụng gói hệ thống)
#  ./install.sh uninstall [--purge]     gỡ bản đang cài (--purge: xoá cả tuỳ chọn, bản hyprland)
#
#  Mỗi máy chỉ cài MỘT bản: hai bản cùng ghi cấu hình GTK, theme, bộ gõ… nên cài cả hai sẽ
#  ghi đè lẫn nhau. Muốn đổi bản: thêm --switch (gỡ bản cũ trước, có hỏi lại).
#
#  Tuỳ chọn thường dùng (cài lần đầu trên Fedora: dùng --all):
#    --all             cài gói hệ thống (sudo dnf) + theme/icon/cursor/font (+ bộ app, bản hyprland)
#    --packages        chỉ cài gói hệ thống
#    --themes          chỉ cài theme/icon/cursor/font (cấp user, không cần sudo)
#    --apps            (hyprland) bộ app như macOS: App Store, Mail, ONLYOFFICE…
#    --login-manager   (kde) đổi màn hình đăng nhập sang Plasma Login Manager
#    --login-screen    (hyprland) màn hình đăng nhập Cupertino riêng (greetd), thay GDM/SDDM
#    --no-apply        (kde) chỉ cài file, chưa áp dụng giao diện
#    --dry-run         (hyprland) chỉ in ra những gì sẽ làm
#    --switch          gỡ bản đang cài rồi cài bản này
#    -y, --yes         không hỏi lại (dùng trong script / máy chủ cấu hình)
#
#  Ví dụ:  ./install.sh kde --all      ·      ./install.sh hyprland --all --apps -y
#  Gỡ:     ./install.sh uninstall      (= ./kde/uninstall.sh  hoặc  ./hyprland/uninstall.sh)
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
ROOT="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
MARK="$CONFIG/cupertino-plasma/edition"

usage() { sed -n '2,/^# ───*$/{/^# ───*$/!p}' "$0" | sed 's/^# \{0,1\}//'; }
[[ $EUID -eq 0 ]] && { echo "Đừng chạy bằng root/sudo. Chạy: ./install.sh $*" >&2; exit 1; }

# ── Bản nào đang được cài? ───────────────────────────────────────────────────
installed_kde() {
  [[ "$(cat "$MARK" 2>/dev/null)" == kde ]] \
    || [[ -e "$HOME/.local/share/kwin/scripts/cupertino-gestures" ]] \
    || [[ -e "$CONFIG/autostart/cupertino-quickshell.desktop" ]]
}
installed_hyprland() {
  [[ "$(cat "$MARK" 2>/dev/null)" == hyprland ]] \
    || [[ "$(readlink "$CONFIG/quickshell" 2>/dev/null)" == */cupertino-plasma/hyprland/quickshell ]] \
    || [[ "$(readlink "$CONFIG/hypr" 2>/dev/null)" == */cupertino-plasma/hyprland/hypr ]]
}

current() { if installed_hyprland; then echo hyprland; elif installed_kde; then echo kde; else echo none; fi; }

# ── Lệnh phụ: status / uninstall / update ───────────────────────────────────
YES=0; for a in "$@"; do [[ "$a" == -y || "$a" == --yes ]] && YES=1; done
case "${1:-}" in
  status)
    cur=$(current)
    ver=$(git -C "$ROOT" describe --tags --always --dirty 2>/dev/null || echo "?")
    if [[ "${2:-}" == --short ]]; then echo "$cur"; exit 0; fi
    echo "edition: $cur"
    echo "repo:    $ROOT"
    echo "version: $ver"
    [[ $cur == kde && -e "$CONFIG/quickshell" ]] && installed_hyprland && echo "cảnh báo: có dấu vết cả bản hyprland"
    exit 0 ;;
  uninstall|remove)
    shift; cur=$(current)
    [[ $cur == none ]] && { echo "Chưa cài bản nào của Cupertino Plasma."; exit 0; }
    args=() udry=0; for a in "$@"; do
      case "$a" in
        --dry-run|-n) udry=1; [[ $cur == hyprland ]] && args+=("$a") ;;
        --purge) [[ $cur == hyprland ]] && args+=("$a") ;;
        -y|--yes) ;;
        *) echo "Tuỳ chọn không hợp lệ: $a" >&2; exit 2 ;;
      esac
    done
    if ((!YES)) && [[ -t 0 ]]; then
      read -r -p "  Gỡ bản \"$cur\" của Cupertino Plasma? [y/N] " yn
      [[ "$yn" =~ ^[Yy] ]] || { echo "Đã huỷ."; exit 1; }
    fi
    if ((udry)) && [[ $cur == kde ]]; then echo "(bản kde chưa hỗ trợ --dry-run)"; exit 0; fi
    bash "$ROOT/$cur/uninstall.sh" "${args[@]}"; r=$?
    ((r == 0 && !udry)) && rm -f "$MARK"
    exit $r ;;
  update)
    cur=$(current)
    [[ $cur == none ]] && { echo "Chưa cài bản nào — chạy ./install.sh trước." >&2; exit 1; }
    if [[ -d "$ROOT/.git" ]]; then
      echo "==> Tải bản mới (git pull)"
      git -C "$ROOT" pull --ff-only || { echo "git pull lỗi (repo có thay đổi riêng?) — dừng." >&2; exit 1; }
    else
      echo "==> Repo không phải bản git — chỉ cài lại từ file hiện có"
    fi
    echo "==> Cài lại bản $cur"
    exec bash "$0" "$cur" ;;
esac

# ── Chọn bản ─────────────────────────────────────────────────────────────────
component="${1:-}"
if [[ -z "$component" || "$component" == -* ]]; then
  [[ "$component" == -h || "$component" == --help ]] && { usage; exit 0; }
  if [[ ! -t 0 ]]; then usage; exit 2; fi
  cat <<'EOF'

  Cupertino Plasma — chọn MỘT bản để cài:

    1) KDE Plasma   — ổn định, dùng hằng ngày. Giữ toàn bộ app và cài đặt của KDE.
    2) Hyprland     — beta. Shell riêng giống macOS nhất: Menu Bar có menu app,
                      Control Center, Cài đặt hệ thống riêng, cài/gỡ app kiểu macOS,
                      cử chỉ bám tay 1:1.

  Mỗi máy chỉ nên cài một bản. Có thể đổi sau: ./install.sh <bản> --switch

EOF
  read -r -p "  Bạn chọn (1/2): " ans
  case "$ans" in 1) component=kde ;; 2) component=hyprland ;; *) echo "Đã huỷ."; exit 1 ;; esac
  read -r -p "  Cài luôn gói hệ thống + theme (khuyên dùng cho lần đầu, cần sudo)? [Y/n] " a2
  if [[ ! "$a2" =~ ^[Nn] ]]; then set -- "$component" --all; else set -- "$component"; fi
fi
shift

kde_args=() hypr_args=() SWITCH=0
for a in "$@"; do
  case "$a" in
    --login-manager|--no-apply) kde_args+=("$a") ;;
    --dry-run|-n|--apps|--login-screen) hypr_args+=("$a") ;;
    --all|--packages|--themes)  kde_args+=("$a"); hypr_args+=("$a") ;;
    --switch)                   SWITCH=1 ;;
    -y|--yes)                   ;;
    -h|--help)                  usage; exit 0 ;;
    *) echo "Tuỳ chọn không hợp lệ: $a" >&2; usage; exit 2 ;;
  esac
done

case "$component" in
  kde)      other=hyprland ;;
  hyprland) other=kde ;;
  all|both)
    echo "Cupertino Plasma chỉ cài MỘT bản mỗi máy (hai bản ghi đè cấu hình của nhau)." >&2
    echo "Chọn: ./install.sh kde   hoặc   ./install.sh hyprland" >&2
    exit 2 ;;
  *) echo "Bản không hợp lệ: $component (kde | hyprland)" >&2; usage; exit 2 ;;
esac

# ── Đã có bản kia? ───────────────────────────────────────────────────────────
if "installed_$other"; then
  if ((!SWITCH)); then
    cat >&2 <<EOF

  Máy này đang cài bản "$other" của Cupertino Plasma.
  Mỗi máy chỉ cài một bản. Muốn chuyển sang "$component":

    ./install.sh $component --switch      (gỡ bản $other rồi cài $component)

  hoặc gỡ thủ công trước:  ./$other/uninstall.sh
EOF
    exit 1
  fi
  if ((!YES)) && [[ -t 0 ]]; then
    read -r -p "  Gỡ bản \"$other\" để cài \"$component\"? [y/N] " yn
    [[ "$yn" =~ ^[Yy] ]] || { echo "Đã huỷ."; exit 1; }
  fi
  echo "==> Gỡ bản $other"
  bash "$ROOT/$other/uninstall.sh" || { echo "Gỡ bản $other lỗi — dừng." >&2; exit 1; }
fi

# ── Cài ──────────────────────────────────────────────────────────────────────
dry=0; for a in "${hypr_args[@]}"; do [[ "$a" == --dry-run || "$a" == -n ]] && dry=1; done
if [[ "$component" == kde ]]; then bash "$ROOT/kde/install.sh" "${kde_args[@]}"; r=$?
else bash "$ROOT/hyprland/install.sh" "${hypr_args[@]}"; r=$?; fi
if ((r == 0 && !dry)); then
  mkdir -p "$(dirname "$MARK")"; echo "$component" > "$MARK"
  # Mục "Cupertino Plasma" trong Launchpad / menu ứng dụng: mở trình cài đặt có giao diện
  # (cập nhật, đổi bản, gỡ) — cho người không quen dòng lệnh.
  mkdir -p "$HOME/.local/share/applications"
  cat > "$HOME/.local/share/applications/cupertino-setup.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Cupertino Plasma
Comment=Update, switch edition or remove Cupertino Plasma
Comment[vi]=Cập nhật, đổi bản hoặc gỡ Cupertino Plasma
Exec=$HOME/.local/share/cupertino-plasma/setup.sh
Icon=system-software-install
Categories=Settings;
Keywords=cupertino;macos;theme;uninstall;update;
Terminal=false
EOF
fi
exit $r
