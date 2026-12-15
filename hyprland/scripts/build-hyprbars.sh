#!/usr/bin/env bash
# Build hyprbars (thanh tiêu đề 3 nút Đỏ–Vàng–Xanh) khớp ĐÚNG bản Hyprland đang
# cài, KHÔNG cần sudo. Lý do: gói hyprland-plugins của COPR thường build cho bản
# Hyprland cũ hơn → "Version mismatch" và plugin không nạp.
#
# Cách làm: tải các gói *-devel cùng phiên bản với thư viện đang cài, giải nén
# vào thư mục cache (không cài vào hệ thống), biên dịch hyprbars từ source RPM
# của hyprland-plugins → ~/.local/lib/hyprland/libhyprbars.so
# (hypr/conf/plugins.lua ưu tiên đường dẫn này).
#
# Chạy lại sau mỗi lần nâng cấp Hyprland:  ~/.local/share/cupertino-plasma/hyprland/scripts/build-hyprbars.sh
set -euo pipefail
# đường dẫn tuyệt đối NGAY từ đầu: script còn cd sang thư mục build (gọi bằng đường dẫn tương đối thì hỏng)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

WORK="${XDG_CACHE_HOME:-$HOME/.cache}/hyprbars-build"
OUT="$HOME/.local/lib/hyprland/libhyprbars.so"
RPMS="$WORK/rpms" ROOT="$WORK/root" SRC="$WORK/src" STUB="$WORK/stub"
log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

command -v g++ >/dev/null || { echo "Cần gcc-c++ (sudo dnf install gcc-c++)"; exit 1; }
HL_VR=$(rpm -q --qf '%{version}-%{release}' hyprland)
log "Hyprland $HL_VR"
rm -rf "$ROOT" "$SRC" "$STUB"; mkdir -p "$RPMS" "$ROOT" "$SRC" "$STUB"

ver() { rpm -q --qf '%{version}-%{release}' "$1" 2>/dev/null || true; }
# <gói -devel>:<gói runtime để lấy đúng phiên bản>
DEVEL=(
  hyprland-devel:hyprland aquamarine-devel:aquamarine hyprcursor-devel:hyprcursor
  hyprgraphics-devel:hyprgraphics hyprlang-devel:hyprlang hyprutils-devel:hyprutils
  hyprwire-devel:hyprwire libdrm-devel:libdrm cairo-devel:cairo
  libxkbcommon-devel:libxkbcommon libinput-devel:libinput wayland-devel:libwayland-server
  libxcb-devel:libxcb xcb-util-errors-devel:xcb-util-errors pixman-devel:pixman
  systemd-devel:systemd pango-devel:pango glib2-devel:glib2 harfbuzz-devel:harfbuzz
  freetype-devel:freetype fontconfig-devel:fontconfig libpng-devel:libpng
  libglvnd-devel:libglvnd libglvnd-core-devel:libglvnd mesa-libgbm-devel:mesa-libgbm
  lua-devel:lua-libs re2-devel:re2 abseil-cpp-devel:abseil-cpp sdbus-cpp-devel:sdbus-cpp
  libuuid-devel:libuuid libseat-devel:libseat libdisplay-info-devel:libdisplay-info
  libevdev-devel:libevdev xcb-util-wm-devel:xcb-util-wm
  xcb-util-renderutil-devel:xcb-util-renderutil xcb-util-devel:xcb-util
  glslang-devel:glslang lcms2-devel:lcms2 libeis-devel:libeis
  glaze-devel: glaze-static: tomlplusplus-devel: hwdata-devel: libliftoff-devel:
)

log "Tải gói -devel (chỉ giải nén cục bộ, không cài)"
cd "$RPMS"
for e in "${DEVEL[@]}"; do
  pkg=${e%%:*} rt=${e#*:}; v=""
  [[ -n "$rt" ]] && v=$(ver "$rt")
  ls "$pkg"-[0-9]*.rpm >/dev/null 2>&1 && [[ -z "$v" || -e "$pkg-$v.x86_64.rpm" || -e "$pkg-$v.noarch.rpm" ]] && continue
  { [[ -n "$v" ]] && dnf download -q --assumeno "$pkg-$v" </dev/null >/dev/null 2>&1; } \
    || dnf download -q --assumeno "$pkg" </dev/null >/dev/null 2>&1 || echo "  (bỏ qua $pkg)"
done
if ! ls hyprland-plugins-*.src.rpm >/dev/null 2>&1; then
  PLUG_VR=$(dnf repoquery -q --assumeno --qf '%{version}-%{release}\n' hyprland-plugins </dev/null 2>/dev/null | sort -V | tail -1 || true)
  dnf download -q --assumeno --source "hyprland-plugins-$PLUG_VR" </dev/null >/dev/null 2>&1
fi

cd "$ROOT"
for r in "$RPMS"/*.rpm; do [[ $r == *.src.rpm ]] || rpm2cpio "$r" | cpio -idm --quiet 2>/dev/null; done
cd "$SRC"; rpm2cpio "$(ls "$RPMS"/hyprland-plugins-*.src.rpm | sort -V | tail -1)" | cpio -idm --quiet
tar xzf ./*.tar.gz
HB=$(ls -d "$SRC"/hyprland-plugins-*/hyprbars | head -1)

# pkg-config trỏ vào cây đã giải nén; .pc phụ thuộc bắc cầu không cần header → stub rỗng
export PKG_CONFIG_SYSROOT_DIR="$ROOT"
export PKG_CONFIG_LIBDIR="$ROOT/usr/lib64/pkgconfig:$ROOT/usr/share/pkgconfig:$STUB"
DEPS="hyprland pixman-1 libdrm libinput libudev wayland-server xkbcommon"
for _ in $(seq 1 10); do
  miss=$(pkg-config --cflags $DEPS 2>&1 | grep -oE "Package '[^']+'|Package [^ ]+ was not found" \
         | sed -E "s/Package '?([^' ]+)'?.*/\1/" | sort -u || true)
  [[ -z "$miss" ]] && break
  for m in $miss; do printf 'Name: %s\nDescription: stub\nVersion: 999\n' "$m" > "$STUB/$m.pc"; done
done

log "Biên dịch $(basename "$(dirname "$HB")")/hyprbars"
cd "$HB"
# shellcheck disable=SC2046
g++ -shared -fPIC -O2 -std=c++23 -Wno-narrowing $(pkg-config --cflags $DEPS) -I"$ROOT/usr/include" \
    ./*.cpp -o "$WORK/libhyprbars.so"
install -Dm755 "$WORK/libhyprbars.so" "$OUT"

# Plugin riêng của MacLand: bật nút 🟡 thu nhỏ cho app GTK4/libadwaita (cùng cây header)
MIN_SRC="$SCRIPT_DIR/../plugins/cupertino-minimize/main.cpp"
MIN_OUT="$(dirname "$OUT")/libcupertino-minimize.so"
if [[ -f "$MIN_SRC" ]]; then
  log "Biên dịch cupertino-minimize"
  # shellcheck disable=SC2046
  g++ -shared -fPIC -O2 -std=c++23 -Wno-narrowing $(pkg-config --cflags $DEPS) -I"$ROOT/usr/include" \
      "$MIN_SRC" -o "$WORK/libcupertino-minimize.so" \
    && install -Dm755 "$WORK/libcupertino-minimize.so" "$MIN_OUT" \
    || echo "  ! Không build được cupertino-minimize (nút 🟡 của app GTK4 sẽ bị mờ) — bỏ qua"
fi

H=$(grep -oP 'GIT_COMMIT_HASH\s+"\K[0-9a-f]+' "$ROOT/usr/include/hyprland/src/version.h")
log "Xong: $OUT (header commit ${H:0:12})"
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  [[ "$HYPRLAND_INSTANCE_SIGNATURE" == "$H"* ]] || echo "  ! Hyprland đang chạy là commit khác — đăng xuất/đăng nhập lại sau khi nâng cấp."
  # cupertino-minimize TRƯỚC, hyprbars SAU: nạp cupertino-minimize giữa phiên làm mất thanh hyprbars
  # của các cửa sổ đang mở; hyprbars khi nạp tự gắn lại thanh cho mọi cửa sổ.
  [[ -f "${MIN_OUT:-}" ]] && hyprctl plugin load "$MIN_OUT" >/dev/null 2>&1 || true
  hyprctl plugin load "$OUT" >/dev/null 2>&1 && hyprctl reload >/dev/null && log "Đã nạp vào session hiện tại"
fi
