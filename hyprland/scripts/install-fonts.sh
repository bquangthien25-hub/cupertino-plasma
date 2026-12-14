#!/usr/bin/env bash
# Font cho văn bản Office (Word/Excel/PowerPoint mở bằng ONLYOFFICE) hiển thị đúng.
#
#   install-fonts.sh               font tự do thay thế cùng kích thước (Carlito = Calibri,
#                                  Caladea = Cambria, Liberation = Arial/Times/Courier)
#                                  + bộ Microsoft Core Fonts (Arial, Times New Roman, Verdana,
#                                  Georgia…) tải trực tiếp theo giấy phép của Microsoft
#   install-fonts.sh <thư mục>     chép thêm mọi font .ttf/.otf/.ttc trong thư mục đó, vd. font
#                                  bạn có bản quyền, hoặc C:\Windows\Fonts của máy Windows:
#                                  install-fonts.sh /run/media/$USER/Windows/Windows/Fonts
#
# Repo KHÔNG kèm sẵn file font Windows/Office: đó là font thương mại, không được phép
# phát hành lại trong một dự án công khai. Script chỉ tải/chép trên máy của chính bạn.
set -euo pipefail
log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
# shellcheck source=lib-dnf.sh
source "$(dirname "$0")/lib-dnf.sh"
DEST="$HOME/.local/share/fonts/cupertino-office"
mkdir -p "$DEST"

log "Font thay thế tự do (DNF)"
dnf_install_safe google-carlito-fonts google-crosextra-caladea-fonts \
  liberation-fonts-all dejavu-fonts-all google-noto-sans-fonts google-noto-serif-fonts cabextract

if ! fc-list | grep -qi "Times New Roman"; then
  log "Microsoft Core Fonts (Arial, Times New Roman, Verdana, Georgia, Comic Sans…)"
  # Gói của dự án mscorefonts2: tải bản gốc Microsoft cho phép phát hành, giải nén bằng cabextract.
  # Gói này KHÔNG có chữ ký GPG → tải về thư mục tạm và so SHA-256 cố định trước khi cài bằng
  # quyền root. Trong gói có sẵn SHA-256 của từng file font tải từ Microsoft, nên cả chuỗi đều
  # được kiểm tra. Bỏ qua bước này: CUPERTINO_MS_FONTS=0
  MS_URL=https://downloads.sourceforge.net/project/mscorefonts2/rpms/msttcore-fonts-installer-2.6-1.noarch.rpm
  MS_SHA256=55d7f3a86533225634ff3ea2384b4356d9665a29cc7eeacff16602a1714afbb4
  if [[ "${CUPERTINO_MS_FONTS:-1}" != 0 ]]; then
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    if curl -fsSL --proto '=https' --tlsv1.2 --max-time 120 -o "$tmp/ms.rpm" "$MS_URL" \
       && echo "$MS_SHA256  $tmp/ms.rpm" | sha256sum -c --quiet -; then
      sudo dnf install -y "$tmp/ms.rpm" || echo "  ! Cài Microsoft Core Fonts lỗi — vẫn có font thay thế ở trên"
    else
      echo "  ! Không tải được hoặc SHA-256 KHÔNG KHỚP — bỏ qua Microsoft Core Fonts (vẫn có font thay thế)"
    fi
  fi
fi

if [[ -n "${1:-}" ]]; then
  [[ -d "$1" ]] || { echo "Không có thư mục: $1"; exit 1; }
  log "Chép font từ $1"
  n=0
  while IFS= read -r -d '' f; do cp -n "$f" "$DEST/" && n=$((n + 1)); done \
    < <(find "$1" -maxdepth 2 -type f \( -iname '*.ttf' -o -iname '*.otf' -o -iname '*.ttc' \) -print0)
  echo "  $n file → $DEST"
fi

log "Cập nhật bộ nhớ đệm font"
fc-cache -f "$HOME/.local/share/fonts" >/dev/null
# ONLYOFFICE (Flatpak) cần quyền đọc thư mục font người dùng
command -v flatpak >/dev/null && flatpak info org.onlyoffice.desktopeditors >/dev/null 2>&1 \
  && flatpak override --user --filesystem=xdg-data/fonts:ro org.onlyoffice.desktopeditors || true
log "Xong. Mở lại ONLYOFFICE để thấy font mới."
