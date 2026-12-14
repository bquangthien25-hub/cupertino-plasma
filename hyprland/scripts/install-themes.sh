#!/usr/bin/env bash
# Cài theme/icon/cursor/font macOS ở cấp user (không cần sudo). Idempotent.
set -euo pipefail

THEMES=~/.themes
ICONS=~/.local/share/icons
FONTS=~/.local/share/fonts
WORK=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/macos-themes.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$THEMES" "$ICONS" "$FONTS"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }

# 1. WhiteSur GTK theme (bản prebuilt trong thư mục release/ của repo)
if [[ ! -d "$THEMES/WhiteSur-Dark" ]]; then
  log "WhiteSur GTK theme"
  git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git "$WORK/gtk"
  for t in WhiteSur-Dark WhiteSur-Light; do
    tar -xf "$WORK/gtk/release/$t.tar.xz" -C "$THEMES"
  done
else log "WhiteSur GTK theme: đã có, bỏ qua"; fi

# 1b. MacTahoe GTK theme (Sáng + Tối) — theme GTK chính, đổi theo Cài đặt → Giao diện
#     (scripts/cupertino-appearance.sh). Cờ -l: cài gtk-Light.css/gtk-Dark.css cho app
#     libadwaita vào ~/.config/gtk-4.0. Installer của MacTahoe XOÁ bản cũ trước rồi mới cài,
#     và gọi setterm (chết khi không có TERM) → luôn đặt TERM để không mất theme giữa chừng.
if [[ ! -d "$THEMES/MacTahoe-Dark" || ! -d "$THEMES/MacTahoe-Light" ]]; then
  log "MacTahoe GTK theme (Light + Dark)"
  git clone --depth 1 https://github.com/vinceliuice/MacTahoe-gtk-theme.git "$WORK/mactahoe"
  (cd "$WORK/mactahoe" && TERM="${TERM:-xterm-256color}" bash ./install.sh -c light -c dark -l) \
    || warn "Cài MacTahoe lỗi — dùng WhiteSur thay thế"
else log "MacTahoe GTK theme: đã có, bỏ qua"; fi

# 2. WhiteSur icon theme (install.sh của repo chỉ copy file vào thư mục đích)
if [[ ! -d "$ICONS/WhiteSur-dark" ]]; then
  log "WhiteSur icon theme"
  git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git "$WORK/icons"
  (cd "$WORK/icons" && bash ./install.sh -d "$ICONS" -n WhiteSur)
else log "WhiteSur icon theme: đã có, bỏ qua"; fi

# 3. apple_cursor (macOS cursor)
if [[ ! -d "$ICONS/macOS" ]]; then
  log "apple_cursor"
  curl -fsSL -o "$WORK/cursor.tar.xz" \
    https://github.com/ful1e5/apple_cursor/releases/latest/download/macOS.tar.xz
  tar -xf "$WORK/cursor.tar.xz" -C "$ICONS"
else log "apple_cursor: đã có, bỏ qua"; fi

# 4. JetBrainsMono Nerd Font
if ! grep -qi "JetBrainsMono Nerd Font" < <(fc-list); then
  log "JetBrainsMono Nerd Font"
  mkdir -p "$FONTS/JetBrainsMonoNerd"
  curl -fsSL -o "$WORK/jbm.tar.xz" \
    https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
  tar -xf "$WORK/jbm.tar.xz" -C "$FONTS/JetBrainsMonoNerd"
  fc-cache -f "$FONTS" >/dev/null
else log "JetBrainsMono Nerd Font: đã có, bỏ qua"; fi

log "Xong. Theme: $THEMES | Icons/Cursor: $ICONS | Fonts: $FONTS"
