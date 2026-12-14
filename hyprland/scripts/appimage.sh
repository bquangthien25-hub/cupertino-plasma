#!/usr/bin/env bash
# Cài AppImage kiểu macOS: kéo vào thư mục "Ứng dụng".
#   appimage.sh open <file>       mở file .AppImage (Nautilus gọi khi nhấp đúp):
#                                 đã nằm trong ~/Applications → chạy; chưa → hỏi
#                                 "Chuyển vào Ứng dụng" / "Mở" (hộp thoại của Quickshell)
#   appimage.sh install <file>    chuyển vào ~/Applications, tạo mục Launchpad/Spotlight, rồi chạy
#   appimage.sh run <file> [args] chạy mà không cài (cũng là lệnh Exec của mục Launchpad)
#   appimage.sh uninstall <id>    xoá AppImage đã cài (id = appimage-<tên>, mục .desktop)
#   appimage.sh cleanup           bỏ mục Launchpad của AppImage đã bị xoá trong Finder
set -u
. "$(dirname "$(readlink -f "$0")")/lib-lang.sh"
APPS="$HOME/Applications"
DESK="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps"
cmd="${1:-}"; arg="${2:-}"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"   # đường dẫn tuyệt đối cho dòng Exec

slug() { basename "$1" | sed -E 's/\.[Aa]pp[Ii]mage$//; s/[-_. ]?(x86_64|amd64|aarch64|arm64|linux|Linux).*$//; s/[^A-Za-z0-9]+/-/g; s/^-|-$//g' | tr 'A-Z' 'a-z'; }

# AppImage type 2 tự mount bằng libfuse.so.2 (gói fuse-libs, Fedora không cài sẵn). Thiếu thì
# chạy kiểu giải nén vào /tmp (APPIMAGE_EXTRACT_AND_RUN, chậm hơn lúc mở) thay vì im lặng không mở.
have_fuse2() { ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2 '; }
run() {
  chmod +x "$1" 2>/dev/null
  if have_fuse2; then setsid -f "$1" "${@:2}" >/dev/null 2>&1 < /dev/null
  else APPIMAGE_EXTRACT_AND_RUN=1 setsid -f "$1" "${@:2}" >/dev/null 2>&1 < /dev/null; fi
}

notify() { command -v notify-send >/dev/null && timeout 3 notify-send -a "Finder" -i "${3:-system-software-install}" "$1" "$2"; }

case "$cmd" in
open)
  [[ -f "$arg" ]] || exit 1
  f=$(realpath "$arg")
  if [[ "$f" == "$APPS"/* ]]; then run "$f"; exit 0; fi
  # hộp thoại kiểu macOS trong shell; không có Quickshell thì dùng zenity
  if quickshell ipc call installer appimage "$f" >/dev/null 2>&1; then exit 0; fi
  if command -v zenity >/dev/null; then
    zenity --question --title "$(basename "$f")" \
      --text "$(t "Move “$(basename "$f")” to Applications so you can open it from Launchpad and Spotlight?" "Chuyển “$(basename "$f")” vào thư mục Ứng dụng để mở từ Launchpad và Spotlight?")" \
      --ok-label "$(t "Move to Applications" "Chuyển vào Ứng dụng")" --cancel-label "$(t "Open" "Mở")" && exec "$0" install "$f"
  fi
  run "$f" ;;

run)
  [[ -f "$arg" ]] || exit 1
  run "$(realpath "$arg")" "${@:3}" ;;

install)
  [[ -f "$arg" ]] || exit 1
  src=$(realpath "$arg"); name=$(slug "$src"); [[ -n "$name" ]] || name=app
  mkdir -p "$APPS" "$DESK" "$ICONS"
  # tên file an toàn cho dòng Exec của .desktop (không " ` $ % \ khoảng trắng…)
  base=$(basename "$src" | sed 's/[^A-Za-z0-9._+-]/-/g'); [[ "$base" == .* || -z "$base" ]] && base="app-$base"
  dst="$APPS/$base"
  if [[ "$src" != "$dst" ]]; then
    # chuyển (như kéo vào Applications); nguồn không ghi được (USB chỉ đọc…) thì sao chép
    mv -f "$src" "$dst" 2>/dev/null || cp -f "$src" "$dst" || { notify "$(t "Couldn’t install" "Không cài được")" "$(basename "$src")"; exit 1; }
  fi
  chmod +x "$dst"

  # Lấy tên, icon, danh mục từ .desktop bên trong AppImage
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  (cd "$tmp" && "$dst" --appimage-extract '*.desktop' >/dev/null 2>&1 && "$dst" --appimage-extract '.DirIcon' >/dev/null 2>&1) || true
  inner=$(find "$tmp/squashfs-root" -maxdepth 1 -name '*.desktop' 2>/dev/null | head -1)
  # giá trị lấy từ AppImage (không tin cậy): một dòng, bỏ ký tự điều khiển, tối đa 200 ký tự
  get() { [[ -n "$inner" ]] && sed -n "/^\[Desktop Entry\]/,/^\[/{s/^$1=//p}" "$inner" | head -1 | tr -d '\000-\037' | cut -c1-200; }
  title=$(get Name); [[ -n "$title" ]] || title=$(basename "$dst" | sed -E 's/\.[Aa]pp[Ii]mage$//')
  comment=$(get Comment); cats=$(get Categories | tr -cd 'A-Za-z0-9;-')
  wmclass=$(get StartupWMClass | tr -cd 'A-Za-z0-9._-'); iname=$(get Icon | tr -cd 'A-Za-z0-9._-')
  icon="application-x-executable"
  # .DirIcon (và <Icon>.png ở gốc) thường là symlink vào usr/share/icons/… → giải nén cả đích,
  # theo tối đa 3 lớp liên kết
  root="$tmp/squashfs-root"
  di=""
  for cand in .DirIcon "$iname.png" "$iname.svg"; do
    [[ -n "$cand" && "$cand" != .png && "$cand" != .svg ]] || continue
    (cd "$tmp" && "$dst" --appimage-extract "$cand" >/dev/null 2>&1) || true
    p="$root/$cand"
    for _ in 1 2 3; do
      [[ -L "$p" ]] || break
      t=$(readlink "$p"); [[ "$t" == /* ]] && t="${t#/}" || t="$(dirname "${p#"$root"/}")/$t"
      t=$(realpath -m --relative-to=/ "/$t")
      (cd "$tmp" && "$dst" --appimage-extract "$t" >/dev/null 2>&1) || true
      p="$root/$t"
    done
    [[ -f "$p" && -s "$p" ]] && { di="$p"; break; }
  done
  if [[ -n "$di" ]]; then
    if [[ -f "$di" ]]; then
      ext=png; head -c 200 "$di" | grep -q '<svg' && ext=svg
      [[ $ext == svg ]] && ICONS="${ICONS%/256x256/apps}/scalable/apps" && mkdir -p "$ICONS"
      cp -f "$di" "$ICONS/appimage-$name.$ext" && icon="$ICONS/appimage-$name.$ext"
    fi
  fi

  cat > "$DESK/appimage-$name.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$title
Comment=$comment
Exec="$SELF" run "$dst" %U
TryExec=$dst
Icon=$icon
Categories=${cats:-Utility;}
${wmclass:+StartupWMClass=$wmclass}
Terminal=false
X-Cupertino-AppImage=$dst
EOF
  update-desktop-database "$DESK" >/dev/null 2>&1 || true
  notify "$(t "Installed “$title”" "Đã cài “$title”")" "$(t "Moved to Applications. Open it from Launchpad or Spotlight." "Đã chuyển vào thư mục Ứng dụng. Mở từ Launchpad hoặc Spotlight.")" "$icon"
  run "$dst" ;;

uninstall)
  id="${arg%.desktop}"
  [[ "$id" =~ ^appimage-[a-z0-9-]+$ ]] || exit 2
  d="$DESK/$id.desktop"
  [[ -f "$d" ]] || exit 1
  f=$(sed -n 's/^X-Cupertino-AppImage=//p' "$d" | head -1)
  # chỉ xoá file thật sự nằm trong ~/Applications (realpath: chặn "..", symlink trỏ ra ngoài)
  if [[ -n "$f" && -f "$f" && ! -L "$f" ]]; then
    rf=$(realpath "$f"); [[ "$rf" == "$(realpath -m "$APPS")"/* ]] && rm -f "$rf"
  fi
  icon=$(sed -n 's/^Icon=//p' "$d" | head -1)
  [[ "$icon" == "${XDG_DATA_HOME:-$HOME/.local/share}"/icons/hicolor/*/apps/appimage-* && "$icon" != *..* ]] && rm -f "$icon"
  rm -f "$d"
  update-desktop-database "$DESK" >/dev/null 2>&1 || true ;;

cleanup)   # AppImage đã bị xoá/đưa vào Thùng rác trong Finder → bỏ mục Launchpad + icon
  for d in "$DESK"/appimage-*.desktop; do
    [[ -f "$d" ]] || continue
    f=$(sed -n 's/^X-Cupertino-AppImage=//p' "$d" | head -1)
    [[ -n "$f" && ! -e "$f" ]] || continue
    icon=$(sed -n 's/^Icon=//p' "$d" | head -1)
    [[ "$icon" == "${XDG_DATA_HOME:-$HOME/.local/share}"/icons/hicolor/*/apps/appimage-* && "$icon" != *..* ]] && rm -f "$icon"
    rm -f "$d"; changed=1
  done
  [[ -n "${changed:-}" ]] && update-desktop-database "$DESK" >/dev/null 2>&1
  exit 0 ;;

*) sed -n '2,10p' "$0"; exit 2 ;;
esac
