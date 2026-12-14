#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  kde/install.sh — Cupertino Plasma, phần KDE Plasma 6 (idempotent, chạy bằng user thường)
#
#  Cách dùng (thường gọi qua ../install.sh):
#    ./install.sh                  cài file cấu hình + áp dụng giao diện
#    ./install.sh --packages       + cài gói hệ thống (sudo dnf, chỉ Fedora)
#    ./install.sh --themes         + cài theme/icon/cursor/font cấp user
#    ./install.sh --login-manager  + đổi màn hình đăng nhập sang Plasma Login Manager
#    ./install.sh --all            = --packages --themes
#    ./install.sh --no-apply       không áp dụng giao diện ngay (chỉ cài file)
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail

KDE_DIR="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
REPO_ROOT="$(cd "$KDE_DIR/.." && pwd)"
STABLE="$HOME/.local/share/cupertino-plasma"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
APPS="$HOME/.local/share/applications"
BACKUP="$HOME/.config_backup_cupertino_$(date +%Y%m%d-%H%M%S)"

PKGS=0 THEMES=0 DM=0 APPLY=1
for a in "$@"; do
  case "$a" in
    --packages)      PKGS=1 ;;
    --themes)        THEMES=1 ;;
    --login-manager) DM=1 ;;
    --all)           PKGS=1 THEMES=1 ;;
    --no-apply)      APPLY=0 ;;
    -h|--help)       sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Tuỳ chọn không hợp lệ: $a (xem --help)" >&2; exit 2 ;;
  esac
done

c_blue=$'\033[1;34m' c_green=$'\033[1;32m' c_yellow=$'\033[1;33m' c_red=$'\033[1;31m' c_off=$'\033[0m'
log()  { printf '%s==>%s %s\n' "$c_blue" "$c_off" "$*"; }
ok()   { printf '  %s✓%s %s\n' "$c_green" "$c_off" "$*"; }
warn() { printf '  %s!%s %s\n' "$c_yellow" "$c_off" "$*"; WARNED=1; }
err()  { printf '  %s✗%s %s\n' "$c_red" "$c_off" "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
WARNED=0

[[ $EUID -eq 0 ]] && { err "Đừng chạy bằng root/sudo. Chạy: ./install.sh"; exit 1; }

# Sao lưu file thường (không phải symlink) trước khi thay
backup() {
  local dst="$1" rel
  [[ -e "$dst" && ! -L "$dst" ]] || return 0
  rel="${dst#"$HOME"/}"
  mkdir -p "$BACKUP/$(dirname "$rel")" && cp -a "$dst" "$BACKUP/$rel"
  warn "sao lưu ${dst/#$HOME/\~} → ${BACKUP/#$HOME/\~}/$rel"
}
# link <nguồn tuyệt đối> <đích>
link() {
  local src="$1" dst="$2"
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then ok "${dst/#$HOME/\~} (đã đúng)"; return; fi
  backup "$dst"; rm -rf "$dst"; mkdir -p "$(dirname "$dst")"
  ln -sfn "$src" "$dst" && ok "${dst/#$HOME/\~} → ${src/#$HOME/\~}"
}
# put <đích> <nhãn>  — nội dung từ stdin; giống thì bỏ qua; không ghi xuyên symlink
put() {
  local dst="$1" label="$2" tmp
  tmp=$(mktemp) || return 1
  cat > "$tmp"
  if [[ -L "$dst" ]]; then ok "$label: symlink, giữ nguyên"; rm -f "$tmp"; return; fi
  if [[ -f "$dst" ]] && cmp -s "$tmp" "$dst"; then ok "$label (đã đúng)"; rm -f "$tmp"; return; fi
  backup "$dst"; mkdir -p "$(dirname "$dst")"
  mv "$tmp" "$dst" && chmod 644 "$dst" && ok "$label → ${dst/#$HOME/\~}"
}
# gen <template .in> <đích>  — thay @HOME@ và @LOGO@
LOGO=start-here
# shellcheck disable=SC1091
[[ -r /etc/os-release ]] && . /etc/os-release && [[ -n "${ID:-}" ]] && LOGO="start-here-$ID"
gen() { sed -e "s|@HOME@|$HOME|g" -e "s|@LOGO@|$LOGO|g" "$1" | put "$2" "$(basename "$2")"; }

# ── 0. Đường dẫn cố định ─────────────────────────────────────────────────────
log "Đường dẫn cố định ${STABLE/#$HOME/\~}"
if [[ -L "$STABLE" && "$(readlink -f "$STABLE")" == "$REPO_ROOT" ]]; then
  ok "${STABLE/#$HOME/\~} (đã đúng)"
elif [[ -e "$STABLE" && ! -L "$STABLE" ]]; then
  err "${STABLE/#$HOME/\~} đã tồn tại và không phải symlink — xoá/di chuyển rồi chạy lại"; exit 1
else
  mkdir -p "$(dirname "$STABLE")" && ln -sfn "$REPO_ROOT" "$STABLE" \
    && ok "${STABLE/#$HOME/\~} → ${REPO_ROOT/#$HOME/\~}"
fi

# ── 1. Gói hệ thống (tuỳ chọn, Fedora) ───────────────────────────────────────
if ((PKGS)); then
  log "Gói hệ thống (sudo dnf)"
  if [[ "${ID:-}" != fedora ]]; then
    warn "chỉ tự cài gói trên Fedora — distro khác hãy cài tay các gói trong README"
  else
    sudo -v || { err "cần sudo"; exit 1; }
    if ! rpm -q plasma-workspace >/dev/null 2>&1; then
      sudo dnf install -y @kde-desktop-environment || warn "cài KDE Plasma thất bại"
    else ok "KDE Plasma đã có"; fi
    # shellcheck source=../hyprland/scripts/lib-dnf.sh
    source "$REPO_ROOT/hyprland/scripts/lib-dnf.sh"
    dnf_install_safe kvantum crystal-dock quickshell rsms-inter-fonts qt6-qttools \
      ibus ibus-unikey ibus-gtk3 ibus-gtk4 git curl sassc \
      papirus-icon-theme papirus-icon-theme-dark papirus-icon-theme-light \
      && ok "đã cài gói cần thiết" || warn "cài một số gói thất bại"
  fi
fi

# ── 2. Màn hình đăng nhập (tuỳ chọn) ─────────────────────────────────────────
# `enable --force` thay luôn liên kết display-manager.service — KHÔNG disable gdm/sddm
# trước, để máy không bao giờ khởi động mà thiếu màn hình đăng nhập.
if ((DM)); then
  log "Màn hình đăng nhập: Plasma Login Manager"
  DM_NOW=$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)
  if [[ "$DM_NOW" == */plasmalogin.service ]]; then ok "đã là Plasma Login Manager"
  else
    rpm -q plasma-login-manager >/dev/null 2>&1 || sudo dnf install -y --skip-broken plasma-login-manager || true
    if systemctl cat plasmalogin.service >/dev/null 2>&1 \
       && sudo systemctl enable --force plasmalogin.service \
       && [[ "$(readlink -f /etc/systemd/system/display-manager.service)" == */plasmalogin.service ]]; then
      ok "đã chuyển (có hiệu lực sau khi khởi động lại)"
    else
      warn "không bật được plasmalogin.service — giữ màn hình đăng nhập cũ"
    fi
  fi
fi

# ── 3. Theme / icon / cursor / font (tuỳ chọn) ───────────────────────────────
if ((THEMES)); then
  log "Theme cấp user (WhiteSur/MacTahoe GTK, icon, cursor, font)"
  bash "$REPO_ROOT/hyprland/scripts/install-themes.sh" || warn "install-themes.sh báo lỗi"
  log "MacTahoe KDE (Dark)"
  if [[ -d "$HOME/.local/share/plasma/look-and-feel/com.github.vinceliuice.MacTahoe-Dark" ]]; then
    ok "đã có"
  else
    TMP=$(mktemp -d) || exit 1
    if GIT_TERMINAL_PROMPT=0 git clone --depth 1 https://github.com/vinceliuice/MacTahoe-kde.git "$TMP/kde" \
       && (cd "$TMP/kde" && ./install.sh -c dark); then ok "đã cài MacTahoe KDE"
    else warn "cài MacTahoe KDE thất bại"; fi
    rm -rf "$TMP"
  fi
fi
# Plasma chỉ liệt kê theme con trỏ trong ~/.icons
if [[ -d "$HOME/.local/share/icons/macOS" ]]; then
  mkdir -p "$HOME/.icons"; ln -sfn "$HOME/.local/share/icons/macOS" "$HOME/.icons/macOS"
fi

# ── 4. File cấu hình ─────────────────────────────────────────────────────────
log "Cài file cấu hình KDE"
# Script cử chỉ KWin (symlink: git pull là cập nhật)
link "$STABLE/kde/kwin/cupertino-gestures" "$HOME/.local/share/kwin/scripts/cupertino-gestures"
# Lệnh áp dụng giao diện
link "$STABLE/kde/bin/cupertino-kde-apply" "$HOME/.local/bin/cupertino-kde-apply"
# Unit bật/tắt Launchpad (cử chỉ chụm 4 ngón gọi qua systemd --user)
link "$STABLE/kde/systemd/cupertino-launchpad-toggle.service" "$CONFIG/systemd/user/cupertino-launchpad-toggle.service"
systemctl --user daemon-reload 2>/dev/null || true
# Biến môi trường IBus chỉ cho phiên Plasma
link "$STABLE/kde/plasma-env/cupertino-ibus.sh" "$CONFIG/plasma-workspace/env/cupertino-ibus.sh"
# Launcher Launchpad (dock) và System menu (logo góc trên trái)
gen "$KDE_DIR/applications/cupertino-launchpad.desktop.in"   "$APPS/cupertino-launchpad.desktop"
gen "$KDE_DIR/applications/cupertino-system-menu.desktop.in" "$APPS/cupertino-system-menu.desktop"
# Crystal Dock: chép (không symlink, vì Crystal Dock tự ghi lại file khi đổi cài đặt)
put "$CONFIG/crystal-dock/KDE/appearance.conf" "Crystal Dock appearance.conf" < "$KDE_DIR/crystal-dock/appearance.conf"
put "$CONFIG/crystal-dock/KDE/panel_1.conf"    "Crystal Dock panel_1.conf"    < "$KDE_DIR/crystal-dock/panel_1.conf"
# Autostart (chỉ trong Plasma)
if [[ -f /usr/share/applications/crystal-dock.desktop ]]; then
  sed -e '/^OnlyShowIn=/d' -e '/^\[Desktop Entry\]/a OnlyShowIn=KDE;' \
      -e 's|^Exec=.*|Exec=env QT_STYLE_OVERRIDE=Breeze /usr/bin/crystal-dock|' \
      /usr/share/applications/crystal-dock.desktop | put "$CONFIG/autostart/crystal-dock.desktop" "autostart Crystal Dock"
else
  warn "chưa cài crystal-dock (./install.sh --packages)"
fi
put "$CONFIG/autostart/cupertino-quickshell.desktop" "autostart Launchpad/System menu" <<EOF
[Desktop Entry]
Type=Application
Name=Cupertino Plasma (Launchpad, System menu)
Exec=qs -p $STABLE/kde/quickshell
OnlyShowIn=KDE;
NoDisplay=true
EOF
# Kvantum dùng theme MacTahoe tối
put "$CONFIG/Kvantum/kvantum.kvconfig" "Kvantum" <<'EOF'
[General]
theme=MacTahoeDark
EOF
# GTK: Plasma bị tắt module đồng bộ GTK (để không ghi đè cấu hình Hyprland), nên ghi
# sẵn giao diện ở đây. Nếu phần Hyprland đã link các file này thì giữ nguyên.
for v in 3.0 4.0; do
  put "$CONFIG/gtk-$v/settings.ini" "GTK $v settings.ini" <<'EOF'
[Settings]
gtk-theme-name=MacTahoe-Dark
gtk-icon-theme-name=Cupertino-Dark
gtk-cursor-theme-name=macOS
gtk-cursor-theme-size=24
gtk-font-name=Inter 11
gtk-decoration-layout=close,minimize,maximize:
gtk-application-prefer-dark-theme=1
gtk-enable-animations=true
EOF
done
# Bộ gõ IBus: Tiếng Anh + Unikey (Telex), chuyển bằng Super+Space
if have gsettings && gsettings list-schemas 2>/dev/null | grep -qx org.freedesktop.ibus.general; then
  if gsettings list-schemas | grep -qx org.freedesktop.ibus.engine.unikey \
     || [[ -d /usr/share/ibus-unikey || -f /usr/share/ibus/component/unikey.xml ]]; then
    gsettings set org.freedesktop.ibus.general preload-engines "['xkb:us::eng', 'Unikey']"
    gsettings set org.freedesktop.ibus.general engines-order "['xkb:us::eng', 'Unikey']"
  fi
  gsettings set org.freedesktop.ibus.general use-system-keyboard-layout true
  gsettings set org.freedesktop.ibus.general.hotkey triggers "['<Super>space']"
  ok "IBus: Super+Space chuyển bộ gõ"
fi

# ── 5. Áp dụng giao diện ─────────────────────────────────────────────────────
if ((APPLY)); then
  log "Áp dụng giao diện"
  if [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]]; then
    "$HOME/.local/bin/cupertino-kde-apply" && rm -f "$CONFIG/autostart/cupertino-firstrun.desktop" \
      || warn "cupertino-kde-apply báo lỗi (xem ở trên)"
  else
    put "$CONFIG/autostart/cupertino-firstrun.desktop" "áp dụng ở lần đăng nhập Plasma đầu tiên" <<EOF
[Desktop Entry]
Type=Application
Name=Cupertino Plasma (first run)
Exec=$HOME/.local/bin/cupertino-kde-apply --firstrun
OnlyShowIn=KDE;
X-KDE-autostart-phase=2
NoDisplay=true
EOF
    ok "không ở phiên Plasma: sẽ tự áp dụng ở lần đăng nhập Plasma đầu tiên (log: ~/.cache/cupertino-kde-apply.log)"
  fi
fi

echo
((WARNED)) && printf '%sXong, có cảnh báo ở trên.%s\n' "$c_yellow" "$c_off" \
           || printf '%sXong.%s Đăng xuất rồi đăng nhập lại phiên Plasma một lần.\n' "$c_green" "$c_off"
