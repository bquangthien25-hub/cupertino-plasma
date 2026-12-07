#!/usr/bin/env bash
# Đảm bảo ~/.config/cupertino-plasma/wallpaper.conf tồn tại và trỏ tới một ảnh CÓ THẬT.
# hyprpaper và hyprlock đều "source" file này: thiếu file (vd. cập nhật repo mà chưa chạy
# lại install.sh) hay ảnh đã bị xoá (vd. nâng cấp Fedora, thư mục f45 → f46) thì hyprpaper
# dừng hẳn (không có hình nền) và màn hình khoá lỗi. Chạy mỗi lần đăng nhập, trước hyprpaper.
conf="$HOME/.config/cupertino-plasma/wallpaper.conf"
cur=$(sed -n 's/^\$wallpaper *= *//p' "$conf" 2>/dev/null | tail -1)
cur="${cur/#\~/$HOME}"
[[ -n "$cur" && -f "$cur" ]] && exit 0

# Ảnh mặc định: bộ hình nền Cupertino (wallpapers/), rồi Fedora mới nhất, ảnh GNOME, ảnh của Hyprland
pick=""
own="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)/wallpapers/02-ribbon-midnight.jpg"
[[ -f "$own" ]] && pick=$own
[[ -n "$pick" ]] || \
for f in $(ls -d /usr/share/backgrounds/f[0-9]*/default 2>/dev/null | sort -V -r); do
  for g in "$f"/*night* "$f"/*.jxl "$f"/*.png "$f"/*.jpg; do [[ -f "$g" ]] && { pick=$g; break 2; }; done
done
[[ -n "$pick" ]] || pick=$(ls /usr/share/backgrounds/gnome/*.{jxl,png,jpg,webp} 2>/dev/null | head -1)
[[ -n "$pick" ]] || pick=$(ls /usr/share/hypr/wall*.png 2>/dev/null | head -1)
[[ -n "$pick" ]] || exit 0

mkdir -p "$(dirname "$conf")"
printf '# Hình nền hiện tại (System Settings → Hình nền / set-wallpaper.sh ghi file này)\n$wallpaper = %s\n' "$pick" > "$conf"
echo "ensure-wallpaper: $pick"
