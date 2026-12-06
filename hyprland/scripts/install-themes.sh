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

# 1. WhiteSur GTK theme (bản prebuilt trong thư mục release/ của repo)
if [[ ! -d "$THEMES/WhiteSur-Dark" ]]; then
  log "WhiteSur GTK theme"
  git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git "$WORK/gtk"
  for t in WhiteSur-Dark WhiteSur-Light; do
    tar -xf "$WORK/gtk/release/$t.tar.xz" -C "$THEMES"
  done
else log "WhiteSur GTK theme: đã có, bỏ qua"; fi

# 1b. MacTahoe GTK theme (Dark) — theme GTK chính (gtk-*/settings.ini). Cờ -l: ghi thêm
#     gtk.css cho app libadwaita/GTK4 vào ~/.config/gtk-4.0 (installer của repo chỉ copy file).
if [[ ! -d "$THEMES/MacTahoe-Dark" ]]; then
  log "MacTahoe GTK theme"
  git clone --depth 1 https://github.com/vinceliuice/MacTahoe-gtk-theme.git "$WORK/mactahoe"
  (cd "$WORK/mactahoe" && bash ./install.sh -c dark -l)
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
if ! fc-list | grep -qi "JetBrainsMono Nerd Font"; then
  log "JetBrainsMono Nerd Font"
  mkdir -p "$FONTS/JetBrainsMonoNerd"
  curl -fsSL -o "$WORK/jbm.tar.xz" \
    https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
  tar -xf "$WORK/jbm.tar.xz" -C "$FONTS/JetBrainsMonoNerd"
  fc-cache -f "$FONTS" >/dev/null
else log "JetBrainsMono Nerd Font: đã có, bỏ qua"; fi

log "Xong. Theme: $THEMES | Icons/Cursor: $ICONS | Fonts: $FONTS"
