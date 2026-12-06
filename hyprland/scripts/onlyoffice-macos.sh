#!/usr/bin/env bash
# ONLYOFFICE: dùng khung cửa sổ của hệ thống (titlebar=system) thay khung tự vẽ.
# Khung tự vẽ của ONLYOFFICE (chạy qua XWayland) có − ▢ × kiểu Windows, chồng lên thanh
# 🔴🟡🟢 của Hyprland và để lại viền xám quanh cửa sổ (bóng trong suốt không hiển thị được).
# Với titlebar=system, cửa sổ chỉ còn một thanh tiêu đề kiểu macOS.
# Chạy mỗi lần đăng nhập (scripts/hypr-appearance.sh); áp dụng cho bản Flatpak và bản RPM.
set -u
n=0
for conf in "$HOME/.var/app/org.onlyoffice.desktopeditors/config/onlyoffice/DesktopEditors.conf" \
            "${XDG_CONFIG_HOME:-$HOME/.config}/onlyoffice/DesktopEditors.conf"; do
  dir=$(dirname "$conf")
  # chỉ đụng tới bản đã cài (thư mục dữ liệu flatpak / cấu hình đã tồn tại)
  case "$conf" in
    "$HOME/.var/app/"*) [[ -d "$HOME/.var/app/org.onlyoffice.desktopeditors" ]] || continue ;;
    *) [[ -d "$dir" ]] || continue ;;
  esac
  mkdir -p "$dir"
  if [[ ! -f "$conf" ]]; then
    printf '[General]\ntitlebar=system\n' > "$conf"
  elif grep -q '^titlebar=' "$conf"; then
    sed -i 's/^titlebar=.*/titlebar=system/' "$conf"
  elif grep -q '^\[General\]' "$conf"; then
    sed -i '/^\[General\]/a titlebar=system' "$conf"
  else
    printf '[General]\ntitlebar=system\n' | cat - "$conf" > "$conf.tmp" && mv "$conf.tmp" "$conf"
  fi
  n=$((n + 1))
done
echo "onlyoffice-macos: $n cấu hình"
