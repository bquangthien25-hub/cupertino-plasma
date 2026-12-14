#!/usr/bin/env python3
"""Lịch sử clipboard cho bảng Clipboard của Quickshell (Super+V). Dữ liệu do cliphist lưu
(autostart.lua: wl-paste --watch cliphist store).

  clipboard.py list           JSON: [{"id", "text", "image", "size"}], mới nhất trước.
                              Ảnh được giải mã một lần vào ~/.cache/cupertino-plasma/clipboard/.
  clipboard.py text ID        in nội dung đầy đủ của mục chữ (khung xem trước)
  clipboard.py copy ID        đưa mục ID lên clipboard (wl-copy)
  clipboard.py delete ID      xoá một mục
  clipboard.py clear          xoá toàn bộ lịch sử
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

LIMIT = 200
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "cupertino-plasma/clipboard"
BINARY = re.compile(r"^\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]$")


def entries():
    try:
        out = subprocess.run(["cliphist", "list", "-preview-width", "400"], capture_output=True,
                             text=True, errors="replace", check=True).stdout
    except (OSError, subprocess.CalledProcessError):
        return []
    rows = []
    for line in out.splitlines():
        ident, _, preview = line.partition("\t")
        if ident.isdigit():
            rows.append((ident, preview, line))
    return rows[:LIMIT]


def find(ident):
    for row in entries():
        if row[0] == ident:
            return row
    sys.exit(f"không có mục {ident}")


def decode(line):
    return subprocess.run(["cliphist", "decode"], input=(line + "\n").encode(), capture_output=True).stdout


def cmd_list():
    CACHE.mkdir(parents=True, exist_ok=True)
    items, keep = [], set()
    for ident, preview, line in entries():
        m = BINARY.match(preview)
        if m:
            size, ext, w, h = m.groups()
            img = CACHE / f"{ident}.{ext.lower()}"
            keep.add(img.name)
            if not img.exists():
                data = decode(line)
                if not data:
                    continue
                img.write_bytes(data)
            items.append({"id": ident, "text": "", "image": str(img), "size": f"{w}×{h} · {size}"})
        else:
            items.append({"id": ident, "text": preview, "image": "", "size": ""})
    for f in CACHE.iterdir():   # ảnh của mục đã bị xoá
        if f.name not in keep:
            f.unlink(missing_ok=True)
    json.dump(items, sys.stdout, ensure_ascii=False)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    arg = sys.argv[2] if len(sys.argv) > 2 else ""
    if cmd == "list":
        cmd_list()
    elif cmd == "text":
        sys.stdout.write(decode(find(arg)[2]).decode("utf-8", "replace"))
    elif cmd == "copy":
        data = decode(find(arg)[2])
        subprocess.run(["wl-copy"], input=data, check=True)
    elif cmd == "delete":
        subprocess.run(["cliphist", "delete"], input=(find(arg)[2] + "\n").encode(), check=True)
    elif cmd == "clear":
        subprocess.run(["cliphist", "wipe"], check=True)
        for f in CACHE.glob("*"):
            f.unlink(missing_ok=True)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
