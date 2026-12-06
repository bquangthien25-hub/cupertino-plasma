#!/usr/bin/env bash
# Cmd+Space: Spotlight. Ưu tiên SpotlightModal của Quickshell (Giai đoạn 3),
# nếu Quickshell chưa chạy thì dùng fuzzel. Bấm lần nữa để đóng (toggle).
if quickshell ipc call spotlight toggle >/dev/null 2>&1; then
  exit 0
fi
pkill -x fuzzel && exit 0
exec fuzzel
