#!/usr/bin/env bash
# Gỡ ứng dụng kiểu macOS (Launchpad → giữ chuột → ✕).
#   uninstall-app.sh check <desktop-id>   in ra loại: flatpak | appimage | rpm | protected | unknown
#   uninstall-app.sh kinds < danh-sách-id  như check, cho nhiều app
#   uninstall-app.sh remove <desktop-id>  gỡ. Mã thoát:
#        0 xong · 1 lỗi/huỷ xác thực · 3 app khác cần gói này (in danh sách) · 4 app hệ thống
# Flatpak: flatpak uninstall (dữ liệu người dùng giữ lại như macOS giữ ~/Library).
# AppImage: xoá khỏi ~/Applications (scripts/appimage.sh).
# RPM: chỉ gỡ khi KHÔNG kéo theo gói khác (dnf kiểm tra trước) → pkexec hỏi mật khẩu.
set -u
cmd="${1:-}"; id="${2:-}"; id="${id%.desktop}"
# id của mục .desktop: chỉ chữ, số, . _ - (không có "/" hay "..") → không thoát khỏi thư mục applications
valid_id() { [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ && "$1" != *..* ]]; }
if [[ "$cmd" != kinds && "$cmd" != "" ]] && ! valid_id "$id"; then echo "id không hợp lệ" >&2; exit 2; fi
HERE="$(dirname "$(realpath "$0")")"

# App lõi của hệ thống — như Safari/Finder trên macOS, không gỡ được
PROTECTED="org.gnome.Nautilus org.gnome.Software org.gnome.Settings kitty org.gnome.Ptyxis
 org.gnome.SystemMonitor org.gnome.DiskUtility org.gnome.Extensions cupertino-appimage
 org.freedesktop.GnomeAbrt org.gnome.Logs firewall-config"
# Gói không bao giờ gỡ (shell, compositor, thành phần desktop)
PROTECTED_PKGS="hyprland quickshell kitty nautilus gnome-software gnome-control-center
 xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-hyprland pipewire wireplumber
 NetworkManager bluez systemd dnf rpm flatpak polkit hyprpolkitagent glibc bash"

# mọi file .desktop trùng id (bản ghi đè trong ~/.local/share + bản gốc của hệ thống)
find_all() {
  local d
  for d in "${XDG_DATA_HOME:-$HOME/.local/share}" ${XDG_DATA_DIRS:-/usr/local/share:/usr/share} \
           "$HOME/.local/share/flatpak/exports/share" /var/lib/flatpak/exports/share; do
    for base in ${d//:/ }; do
      [[ -f "${base%/}/applications/$id.desktop" ]] && echo "${base%/}/applications/$id.desktop"
    done
  done | awk '!seen[$0]++'
}
find_desktop() { find_all | head -1; }
# file .desktop do gói RPM cài (bỏ qua bản ghi đè của người dùng)
rpm_desktop() {
  local f
  command -v rpm >/dev/null || return
  while read -r f; do
    rpm -qf "$(realpath "$f")" >/dev/null 2>&1 && { realpath "$f"; return; }
  done < <(find_all)
}

kind() {
  [[ " $PROTECTED " == *" $id "* ]] && { echo protected; return; }
  [[ "$id" == appimage-* ]] && { echo appimage; return; }
  local f
  while read -r f; do
    if [[ "$f" == */flatpak/exports/* ]] || grep -q '^X-Flatpak=' "$f"; then echo flatpak; return; fi
  done < <(find_all)
  f=$(rpm_desktop)
  if [[ -n "$f" ]]; then
    local p; p=$(rpm -qf --qf '%{NAME}\n' "$f" | head -1)
    [[ " $(echo $PROTECTED_PKGS) " == *" $p "* ]] && { echo protected; return; }
    echo rpm; return
  fi
  echo unknown
}

case "$cmd" in
check) kind ;;
kinds)   # đọc nhiều id từ stdin, in "id<TAB>loại" (Launchpad dùng để biết app nào có ✕)
  # nhanh: một lần rpm -qf cho mọi file (mỗi file đúng một dòng kết quả)
  ids=() files=()
  while read -r id; do
    id="${id%.desktop}"; valid_id "$id" || continue
    if [[ " $PROTECTED " == *" $id "* ]]; then printf '%s\tprotected\n' "$id"; continue; fi
    if [[ "$id" == appimage-* ]]; then printf '%s\tappimage\n' "$id"; continue; fi
    fp=""; first=""
    while read -r f; do
      [[ -n "$first" ]] || first="$f"
      if [[ "$f" == */flatpak/exports/* ]] || grep -q '^X-Flatpak=' "$f"; then fp=1; break; fi
    done < <(find_all)
    if [[ -n "$fp" ]]; then printf '%s\tflatpak\n' "$id"; continue; fi
    [[ -n "$first" ]] || { printf '%s\tunknown\n' "$id"; continue; }
    # bản ghi đè trong ~/.local/share → dùng bản hệ thống cuối cùng tìm thấy
    last=$(find_all | tail -1)
    ids+=("$id"); files+=("$(realpath "$last")")
  done
  if ((${#files[@]})); then
    mapfile -t owners < <(LC_ALL=C rpm -qf --qf '%{NAME}\n' "${files[@]}" 2>&1)
    # file thuộc nhiều gói → nhiều dòng, lệch thứ tự: tra lại từng file
    if (( ${#owners[@]} != ${#files[@]} )); then
      owners=(); for f in "${files[@]}"; do owners+=("$(LC_ALL=C rpm -qf --qf '%{NAME}\n' "$f" 2>&1 | head -1)"); done
    fi
    for i in "${!ids[@]}"; do
      o="${owners[$i]:-}"
      if [[ -z "$o" || "$o" == *" not owned "* || "$o" == *"No such file"* ]]; then k=unknown
      elif [[ " $(echo $PROTECTED_PKGS) " == *" $o "* ]]; then k=protected
      else k=rpm; fi
      printf '%s\t%s\n' "${ids[$i]}" "$k"
    done
  fi ;;
remove)
  k=$(kind)
  case "$k" in
  appimage) exec "$HERE/appimage.sh" uninstall "$id" ;;
  flatpak)
    f=$(find_all | while read -r x; do grep -q '^X-Flatpak=' "$x" && { echo "$x"; break; }; done)
    [[ -n "$f" ]] || f=$(find_desktop)
    app=$(sed -n 's/^X-Flatpak=//p' "$f" | head -1); [[ -n "$app" ]] || app="$id"
    if flatpak info --user "$app" >/dev/null 2>&1; then scope=--user; else scope=--system; fi
    flatpak uninstall -y --noninteractive "$scope" "$app" ;;
  rpm)
    f=$(rpm_desktop)
    pkg=$(rpm -qf --qf '%{NAME}\n' "$f" | head -1)
    srpm=$(rpm -q --qf '%{SOURCERPM}\n' "$pkg" | head -1)
    # Gói khác phụ thuộc vào gói này? Có → không gỡ (tránh gỡ dây chuyền làm hỏng hệ thống).
    # Gói con cùng nguồn (firefox-langpacks…) được gỡ cùng.
    deps=() same=()
    while read -r d; do
      [[ -z "$d" || "$d" == "$pkg" ]] && continue
      if [[ "$(rpm -q --qf '%{SOURCERPM}\n' "$d" | head -1)" == "$srpm" ]]; then same+=("$d"); else deps+=("$d"); fi
    done < <(rpm -q --whatrequires "$pkg" --qf '%{NAME}\n' 2>/dev/null | grep -v '^no package' | sort -u)
    if ((${#deps[@]})); then printf '%s\n' "${deps[@]}" | head -5; exit 3; fi
    pkexec dnf remove -y "$pkg" "${same[@]}" ;;
  protected) exit 4 ;;
  *) exit 1 ;;
  esac ;;
*) sed -n '2,8p' "$0"; exit 2 ;;
esac
