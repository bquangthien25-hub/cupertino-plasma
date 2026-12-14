#!/usr/bin/env bash
# Bộ ứng dụng mặc định — tương đương các app có sẵn của macOS (CẦN SUDO cho phần DNF).
#   bash ~/.local/share/cupertino-plasma/hyprland/scripts/install-apps.sh
# Hoặc: ./install.sh --apps   (đã gồm trong --all)
#
#   macOS               →  app cài ở đây
#   App Store           →  GNOME Software (Fedora + Flathub)
#   Safari              →  Firefox
#   Mail / Calendar     →  Thunderbird / GNOME Calendar
#   Contacts / Maps     →  GNOME Contacts / GNOME Maps
#   Photos / Preview    →  Loupe / Papers (PDF)
#   QuickTime / Music   →  Showtime / Decibels
#   Photo Booth         →  Snapshot
#   Pages/Numbers/Keynote → ONLYOFFICE (Flathub)
#   Notes / TextEdit    →  GNOME Text Editor
#   Calculator / Clock / Weather, Activity Monitor, Disk Utility, Archive Utility
#
# Đặt CUPERTINO_SKIP_FLATPAK=1 để bỏ qua phần Flathub.
set -euo pipefail
log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
# shellcheck source=lib-dnf.sh
source "$(dirname "$0")/lib-dnf.sh"

DNF_APPS=(
  gnome-software
  firefox
  nautilus file-roller
  gnome-text-editor gnome-calculator gnome-clocks gnome-weather
  gnome-calendar gnome-contacts gnome-maps
  loupe papers showtime decibels snapshot
  gnome-system-monitor gnome-disk-utility baobab
  flatpak
)
FLATPAK_APPS=(
  org.onlyoffice.desktopeditors   # Pages / Numbers / Keynote (mở .docx .xlsx .pptx)
  org.mozilla.Thunderbird         # Mail
)

log "Cài app từ Fedora (DNF)"
dnf_install_safe "${DNF_APPS[@]}"

if [[ "${CUPERTINO_SKIP_FLATPAK:-0}" != 1 ]]; then
  log "Bật Flathub (để App Store có đủ ứng dụng)"
  sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  # Fedora có remote "fedora" bị lọc; Flathub đầy đủ nên ưu tiên
  sudo flatpak remote-modify --enable flathub || true

  log "Cài app từ Flathub: ${FLATPAK_APPS[*]}"
  # từng app một: một app Flathub lỗi không chặn app còn lại
  for app in "${FLATPAK_APPS[@]}"; do
    sudo flatpak install -y --noninteractive flathub "$app" || printf '\033[1;33m!\033[0m Chưa cài được %s (Flathub)\n' "$app" >&2
  done

  # App Flatpak đọc font người dùng (~/.local/share/fonts) — cần cho ONLYOFFICE
  # nhận font Office cài bằng scripts/install-fonts.sh
  flatpak override --user --filesystem=xdg-data/fonts:ro --filesystem=~/.fonts:ro org.onlyoffice.desktopeditors || true
fi

# Một bộ Office là đủ: ONLYOFFICE mở .docx/.xlsx/.pptx giống Microsoft Office hơn, nên gỡ
# LibreOffice mà Fedora cài sẵn (hỏi trước; CUPERTINO_KEEP_LIBREOFFICE=1 để giữ).
if [[ "${CUPERTINO_KEEP_LIBREOFFICE:-0}" != 1 ]] && rpm -q libreoffice-core >/dev/null 2>&1 \
   && flatpak info org.onlyoffice.desktopeditors >/dev/null 2>&1; then
  ans=y
  if [[ -t 0 ]]; then read -rp "Gỡ LibreOffice (đã có ONLYOFFICE thay thế)? [Y/n] " ans; ans=${ans:-y}; fi
  if [[ $ans == [Yy]* ]]; then
    log "Gỡ LibreOffice"
    sudo dnf remove -y 'libreoffice*' || true
  fi
fi

# Quick Look (bấm Space trong Finder) xem tài liệu Office bằng ONLYOFFICE: Sushi gọi cứng
# /usr/bin/libreoffice để đổi sang PDF → máy không có LibreOffice thật thì đặt scripts/office-preview.sh vào đó
if flatpak info org.onlyoffice.desktopeditors >/dev/null 2>&1 && ! rpm -q libreoffice-core >/dev/null 2>&1; then
  if [[ ! -e /usr/bin/libreoffice ]] || grep -qE "Cupertino Plasma|MacLand" /usr/bin/libreoffice 2>/dev/null; then
    log "Quick Look cho tài liệu Office (dùng ONLYOFFICE)"
    sudo install -m755 "$(dirname "$0")/office-preview.sh" /usr/bin/libreoffice || true
  fi
fi

# ONLYOFFICE làm app mặc định cho văn bản Office
for mt in application/vnd.openxmlformats-officedocument.wordprocessingml.document application/msword \
          application/vnd.openxmlformats-officedocument.spreadsheetml.sheet application/vnd.ms-excel \
          application/vnd.openxmlformats-officedocument.presentationml.presentation application/vnd.ms-powerpoint \
          application/vnd.oasis.opendocument.text application/vnd.oasis.opendocument.spreadsheet \
          application/vnd.oasis.opendocument.presentation; do
  xdg-mime default org.onlyoffice.desktopeditors.desktop "$mt" 2>/dev/null || true
done

log "Xong. Font cho văn bản Office: scripts/install-fonts.sh"
