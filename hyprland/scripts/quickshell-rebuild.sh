#!/usr/bin/env bash
# Quickshell dùng API nội bộ của Qt nên phải được build đúng bản Qt đang cài. Fedora hay nâng Qt
# (6.11.2 → 6.11.3…) trước khi build lại quickshell; lệch như vậy dễ làm Menu Bar / Dock crash.
# Script này phát hiện lệch và build lại gói quickshell từ mã nguồn của chính Fedora.
#   quickshell-rebuild.sh check     JSON: {"rpm":true,"built":"6.11.2","system":"6.11.3","mismatch":true}
#   quickshell-rebuild.sh notify    lệch thì hiện thông báo có nút "Build lại" (autostart gọi lúc đăng nhập)
#   quickshell-rebuild.sh open      mở Terminal chạy "rebuild" (cần nhập mật khẩu)
#   quickshell-rebuild.sh rebuild   build lại + cài đè + chạy lại Quickshell (chạy trong Terminal)
# Khi Fedora phát hành bản build lại chính thức (release cao hơn), dnf upgrade tự thay bản tự build.
set -uo pipefail
SCRIPTS="$(dirname "$(readlink -f "$0")")"
. "$SCRIPTS/lib-lang.sh"

QS=$(command -v quickshell || true)

built_qt() {   # bản Qt lúc build quickshell: chuỗi "6.x.y" nằm sẵn trong file chạy
  [[ -n $QS ]] || return
  LC_ALL=C tr -c '[:print:]' '\n' < "$QS" | grep -m1 -xE '6\.[0-9]+\.[0-9]+'
}
system_qt() { rpm -q --qf '%{VERSION}' qt6-qtbase 2>/dev/null; }
from_rpm() { [[ -n $QS ]] && rpm -qf "$QS" >/dev/null 2>&1; }

check() {
  local b s rpm=false mm=false
  b=$(built_qt); s=$(system_qt)
  from_rpm && rpm=true
  [[ $rpm == true && -n $b && -n $s && $b != "$s" ]] && mm=true
  printf '{"rpm":%s,"built":"%s","system":"%s","mismatch":%s}\n' "$rpm" "$b" "$s" "$mm"
}

open_terminal() {
  local cmd="$SCRIPTS/quickshell-rebuild.sh rebuild" t
  for t in ptyxis kgx gnome-terminal kitty foot; do command -v $t >/dev/null && break; done
  case $t in
    ptyxis) exec ptyxis -- bash -c "$cmd; read -rp '⏎'" ;;
    kgx|gnome-terminal) exec $t -- bash -c "$cmd; read -rp '⏎'" ;;
    *) exec $t bash -c "$cmd; read -rp '⏎'" ;;
  esac
}

rebuild() {
  local dir="${XDG_CACHE_HOME:-$HOME/.cache}/cupertino-plasma/quickshell-rebuild" b s
  b=$(built_qt); s=$(system_qt)
  from_rpm || { echo "$(t "Quickshell wasn't installed from an RPM package — rebuild it the way you installed it." \
                          "Quickshell không được cài từ gói RPM — hãy build lại theo cách bạn đã cài.")"; exit 1; }
  echo "==> $(t "Rebuilding Quickshell for Qt" "Build lại Quickshell cho Qt") $s ($(t "was built for" "đang build cho") ${b:-?})"
  echo "==> $(t "Installing build tools (asks for your password)…" "Cài công cụ build (sẽ hỏi mật khẩu)…")"
  sudo dnf install -y rpm-build dnf-plugins-core && sudo dnf builddep -y quickshell || exit 1
  rm -rf "$dir"; mkdir -p "$dir" && cd "$dir" || exit 1
  echo "==> $(t "Downloading Fedora's source package…" "Tải mã nguồn gói của Fedora…")"
  dnf download --source quickshell || exit 1
  echo "==> $(t "Building (a few minutes)…" "Đang build (vài phút)…")"
  rpmbuild --define "_topdir $dir/build" --rebuild quickshell-*.src.rpm || exit 1
  local rpm; rpm=$(ls "$dir"/build/RPMS/*/quickshell-[0-9]*.rpm 2>/dev/null | grep -v -E 'debug(info|source)' | head -1)
  [[ -n $rpm ]] || { echo "$(t "Build finished but no package was found." "Build xong nhưng không thấy gói.")"; exit 1; }
  echo "==> $(t "Installing" "Cài") ${rpm##*/}"
  sudo dnf reinstall -y "$rpm" || sudo dnf install -y "$rpm" || exit 1
  # Chạy lại Quickshell bằng bản mới. Dừng bằng SIGTERM = dừng có chủ ý (quickshell-session.sh không tự
  # chạy lại) → chạy lại qua Hyprland để có đủ biến môi trường của phiên.
  if hyprctl version >/dev/null 2>&1; then
    echo "==> $(t "Restarting the menu bar and Dock…" "Chạy lại Menu Bar và Dock…")"
    pkill -TERM -x quickshell; sleep 2
    hyprctl eval "hl.exec_cmd([[$SCRIPTS/quickshell-session.sh]])" >/dev/null
  fi
  rm -rf "$dir"
  echo "✓ $(t "Done: Quickshell now matches Qt" "Xong: Quickshell đã khớp Qt") $(built_qt)"
}

case "${1:-check}" in
  check) check ;;
  notify)
    j=$(check)
    [[ $j == *'"mismatch":true'* ]] || exit 0
    b=$(built_qt); s=$(system_qt)
    act=$(timeout 600 notify-send -a MacLand -i dialog-warning -A rebuild="$(t "Rebuild" "Build lại")" \
          "$(t "Quickshell needs a rebuild" "Quickshell cần build lại")" \
          "$(t "It was built for Qt $b but the system now has Qt $s, which can make the menu bar and Dock crash." \
               "Gói được build cho Qt $b nhưng máy đã lên Qt $s, có thể làm Menu Bar và Dock bị crash.")" 2>/dev/null)
    [[ $act == rebuild ]] && open_terminal
    ;;
  open) open_terminal ;;
  rebuild) rebuild ;;
  *) echo "$(t "Usage" "Cách dùng"): $0 check|notify|open|rebuild" >&2; exit 2 ;;
esac
