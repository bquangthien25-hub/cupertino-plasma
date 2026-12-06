#!/usr/bin/env bash
# Firefox: nút thanh tiêu đề kiểu macOS (🔴🟡🟢, hiện ký hiệu khi rê chuột) thay cho − ▢ ×.
# Áp dụng cho mọi profile Firefox của người dùng (bản RPM và Flatpak). Chạy mỗi lần đăng
# nhập Hyprland (scripts/hypr-appearance.sh) để profile mới tạo cũng được áp dụng.
# Chỉ thêm/thay một khối có đánh dấu trong chrome/userChrome.css và user.js của profile,
# không đụng phần người dùng tự viết. Gỡ: xoá khối "cupertino-plasma" trong hai file đó.
set -u

BEGIN="/* cupertino-plasma:begin */" END="/* cupertino-plasma:end */"
read -r -d '' CSS <<'EOF'
/* cupertino-plasma:begin */
/* Nút cửa sổ kiểu macOS — do Cupertino Plasma (Hyprland) thêm, xem scripts/firefox-macos.sh */
.titlebar-buttonbox-container { -moz-box-ordinal-group: 0 !important; order: -1 !important; }
.titlebar-buttonbox { margin-inline: 10px 6px !important; gap: 0 !important; }
.titlebar-button { padding: 0 4px !important; background: none !important; box-shadow: none !important;
  list-style-image: none !important; color: transparent !important; stroke: transparent !important; }
.titlebar-button > .toolbarbutton-icon {
  width: 12px !important; height: 12px !important; min-height: 12px !important;
  padding: 0 !important; border-radius: 50% !important; background-color: #ff5f57 !important;
  list-style-image: none !important; -moz-context-properties: none !important;
  stroke: transparent !important; fill: transparent !important; color: transparent !important;
  box-shadow: inset 0 0 0 .5px rgba(0,0,0,.18) !important;
}
.titlebar-min > .toolbarbutton-icon { background-color: #febc2e !important; }
.titlebar-max > .toolbarbutton-icon,
.titlebar-restore > .toolbarbutton-icon { background-color: #28c840 !important; }
.titlebar-buttonbox:hover .titlebar-close > .toolbarbutton-icon {
  list-style-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 12 12'%3E%3Cpath d='M4 4l4 4M8 4l-4 4' stroke='%234d0000' stroke-width='1.3' stroke-linecap='round'/%3E%3C/svg%3E") !important; }
.titlebar-buttonbox:hover .titlebar-min > .toolbarbutton-icon {
  list-style-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 12 12'%3E%3Cpath d='M3.5 6h5' stroke='%235a3d00' stroke-width='1.3' stroke-linecap='round'/%3E%3C/svg%3E") !important; }
.titlebar-buttonbox:hover .titlebar-max > .toolbarbutton-icon,
.titlebar-buttonbox:hover .titlebar-restore > .toolbarbutton-icon {
  list-style-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 12 12'%3E%3Cpath d='M3.6 3.6h3.2L3.6 6.8zM8.4 8.4H5.2L8.4 5.2z' fill='%23003d00'/%3E%3C/svg%3E") !important; }
:root:-moz-window-inactive .titlebar-buttonbox:not(:hover) .titlebar-button > .toolbarbutton-icon { background-color: #5a5a5e !important; }
/* cupertino-plasma:end */
EOF
PREFS='// cupertino-plasma: cho phép userChrome.css (nút cửa sổ kiểu macOS)
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("widget.gtk.non-native-titlebar-buttons.enabled", true);'

ROOTS=("$HOME/.mozilla/firefox" "${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox"
       "$HOME/.var/app/org.mozilla.firefox/.mozilla/firefox"
       "$HOME/.var/app/org.mozilla.firefox/config/mozilla/firefox")
n=0
for root in "${ROOTS[@]}"; do
  [[ -f "$root/profiles.ini" ]] || continue
  for prof in "$root"/*/; do
    [[ -f "$prof/prefs.js" || -f "$prof/times.json" ]] || continue
    mkdir -p "$prof/chrome"
    css="$prof/chrome/userChrome.css"
    # thay khối cũ (nếu có) bằng khối mới
    if [[ -f "$css" ]]; then
      awk -v b="$BEGIN" -v e="$END" 'index($0,b){skip=1} !skip{print} index($0,e){skip=0}' "$css" > "$css.tmp" && mv "$css.tmp" "$css"
    fi
    printf '%s\n' "$CSS" >> "$css"
    js="$prof/user.js"
    if ! grep -q "cupertino-plasma" "$js" 2>/dev/null; then printf '%s\n' "$PREFS" >> "$js"; fi
    n=$((n + 1))
  done
done
echo "firefox-macos: $n profile"
