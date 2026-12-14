#!/usr/bin/env bash
# MacLand — cài bằng một dòng lệnh:
#   curl -fsSL https://raw.githubusercontent.com/bquangthien25-hub/macland/master/get.sh | bash
# Tải repo về ~/macland (đổi bằng MACLAND_DIR=…) rồi chạy ./install.sh --all.
# Truyền tuỳ chọn khác:  … | bash -s -- --login-screen
set -euo pipefail
REPO="https://github.com/bquangthien25-hub/macland.git"
DIR="${MACLAND_DIR:-$HOME/macland}"

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Run this as your normal user, not root/sudo. · Chạy bằng tài khoản thường, không dùng sudo."
command -v dnf >/dev/null || die "MacLand's installer needs Fedora (dnf). Other distros: see README. · Trình cài cần Fedora (dnf)."
command -v git >/dev/null || { say "Installing git · Cài git"; sudo dnf install -y git-core; }

if [ -d "$DIR/.git" ]; then
  say "Updating $DIR · Cập nhật $DIR"
  git -C "$DIR" fetch --quiet --tags --force origin
else
  [ -e "$DIR" ] && die "$DIR already exists and is not a MacLand clone. Set MACLAND_DIR=… · $DIR đã tồn tại."
  say "Downloading MacLand to $DIR · Tải MacLand về $DIR"
  git clone --quiet "$REPO" "$DIR"
fi
# Dùng bản phát hành mới nhất (tag vX.Y.Z), không lấy thay đổi chưa phát hành
tag=$(git -C "$DIR" tag -l 'v[0-9]*' --sort=-v:refname --merged origin/master | head -1)
if [ -n "$tag" ]; then
  say "MacLand ${tag#v}"
  git -C "$DIR" merge --quiet --ff-only "$tag" 2>/dev/null || git -C "$DIR" reset --quiet --keep "$tag"
fi

args=("$@"); [ ${#args[@]} -gt 0 ] || args=(--all)
cd "$DIR"
# Khi chạy qua "curl | bash", stdin là script: đọc câu hỏi từ bàn phím (/dev/tty) nếu có
if [ -r /dev/tty ]; then exec ./install.sh "${args[@]}" </dev/tty; else exec ./install.sh "${args[@]}" -y; fi
