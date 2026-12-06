#!/usr/bin/env bash
# Ứng dụng mặc định cho app Cài đặt (thay GNOME Settings → Ứng dụng mặc định). Dùng xdg-mime.
#   default-apps.sh list MIME            các app mở được MIME: "<id.desktop>\t<Tên>"
#   default-apps.sh get MIME             app mặc định hiện tại
#   default-apps.sh set ID MIME [MIME…]  đặt ID làm mặc định cho các MIME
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
    *) echo "dùng: list MIME | get MIME | set ID MIME…" >&2; exit 2 ;;
esac
