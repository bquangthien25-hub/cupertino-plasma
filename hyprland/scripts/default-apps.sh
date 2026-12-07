#!/usr/bin/env bash
# Ứng dụng mặc định cho app Cài đặt (thay GNOME Settings → Ứng dụng mặc định). Dùng xdg-mime.
#   default-apps.sh list MIME            các app mở được MIME: "<id.desktop>\t<Tên>"
#   default-apps.sh get MIME             app mặc định hiện tại
#   default-apps.sh set ID MIME [MIME…]  đặt ID làm mặc định cho các MIME
#   default-apps.sh fix                  mặc định kiểu macOS cho loại tệp hay bị app khác "giành"
#                                        khi cài (kitty nhận thư mục/ảnh/văn bản, GIMP nhận ảnh và PDF,
#                                        ONLYOFFICE nhận .txt): thư mục → Finder, ảnh → Xem ảnh,
#                                        PDF → Papers, văn bản → Text Editor. Chỉ đổi loại tệp chưa có
#                                        mặc định hoặc đang bị các app đó giành; lựa chọn người dùng
#                                        tự đặt giữ nguyên. install.sh và mỗi lần đăng nhập gọi lệnh này.
set -euo pipefail

valid_mime() { [[ $1 =~ ^[a-z][a-z0-9.+-]*/[A-Za-z0-9.+_-]+$ ]]; }
valid_id()   { [[ $1 =~ ^[A-Za-z0-9._-]+\.desktop$ ]]; }

dirs() {
    local IFS=:
    for d in ${XDG_DATA_HOME:-$HOME/.local/share} ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
        [[ -d $d/applications ]] && echo "$d/applications"
    done
    [[ -d /var/lib/flatpak/exports/share/applications ]] && echo /var/lib/flatpak/exports/share/applications
    [[ -d $HOME/.local/share/flatpak/exports/share/applications ]] && echo "$HOME/.local/share/flatpak/exports/share/applications"
}

case ${1:-} in
    list)
        valid_mime "${2:-}" || { echo "MIME không hợp lệ" >&2; exit 2; }
        declare -A seen=()
        while IFS= read -r d; do
            for f in "$d"/*.desktop; do
                [[ -f $f ]] || continue
                id=${f##*/}
                [[ -n ${seen[$id]:-} ]] && continue
                seen[$id]=1
                # chỉ mục [Desktop Entry]; bỏ app ẩn
                awk -v m="$2" -v id="$id" '
                    /^\[/ { sec = $0; next }
                    sec != "[Desktop Entry]" { next }
                    /^Name=/ && name == "" { name = substr($0, 6) }
                    /^MimeType=/ { n = split(substr($0, 10), a, ";"); for (i = 1; i <= n; i++) if (a[i] == m) ok = 1 }
                    /^(NoDisplay|Hidden)=true/ { hidden = 1 }
                    END { if (ok && !hidden && name != "") printf "%s\t%s\n", id, name }' "$f"
            done
        done < <(dirs)
        ;;
    get)
        valid_mime "${2:-}" || { echo "MIME không hợp lệ" >&2; exit 2; }
        xdg-mime query default "$2" 2>/dev/null || true
        ;;
    set)
        valid_id "${2:-}" || { echo "ID không hợp lệ" >&2; exit 2; }
        id=$2
        shift 2
        [[ $# -ge 1 ]] || { echo "thiếu MIME" >&2; exit 2; }
        for m in "$@"; do valid_mime "$m" || { echo "MIME không hợp lệ: $m" >&2; exit 2; }; done
        xdg-mime default "$id" "$@"
        ;;
    fix)
        GRABBERS=" kitty-open.desktop org.gimp.GIMP.desktop gimp.desktop org.onlyoffice.desktopeditors.desktop onlyoffice-desktopeditors.desktop "
        have() { local d; while IFS= read -r d; do [[ -f $d/$1 ]] && return 0; done < <(dirs); return 1; }
        first() { local a; for a in "$@"; do have "$a" && { echo "$a"; return 0; }; done; return 0; }
        fix() {   # fix APP MIME…
            local app=$1 m cur; shift
            [[ -n $app ]] || return 0
            for m in "$@"; do
                cur=$(xdg-mime query default "$m" 2>/dev/null || true)
                [[ $cur == "$app" ]] && continue
                [[ -z $cur || $GRABBERS == *" $cur "* ]] || continue
                xdg-mime default "$app" "$m" 2>/dev/null || true
            done
        }
        fix "$(first org.gnome.Nautilus.desktop org.kde.dolphin.desktop thunar.desktop nemo.desktop)" inode/directory
        fix "$(first org.gnome.Loupe.desktop org.gnome.eog.desktop)" \
            image/png image/jpeg image/gif image/webp image/bmp image/tiff image/svg+xml image/avif image/heic image/jxl
        fix "$(first org.gnome.Papers.desktop org.gnome.Evince.desktop)" application/pdf
        fix "$(first org.gnome.TextEditor.desktop org.gnome.gedit.desktop)" \
            text/plain text/markdown text/x-log application/x-shellscript text/x-python text/x-csrc text/x-c++src application/json application/xml
        ;;
    *) echo "dùng: list MIME | get MIME | set ID MIME… | fix" >&2; exit 2 ;;
esac
