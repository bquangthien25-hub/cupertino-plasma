#!/usr/bin/env python3
"""In id (không có .desktop) của các app KHÔNG dành cho desktop đang chạy, mỗi dòng một id.

Quickshell không đọc OnlyShowIn / NotShowIn của file .desktop, nên Launchpad hiện cả app
chỉ dành cho XFCE / KDE / GNOME (Bluetooth Adapters của XFCE, bản "GNOME System Monitor"
riêng cho KDE trùng với System Monitor, Extension Manager / Tweaks chỉ chạy trên GNOME…).
Dùng bởi quickshell/services/AppSearch.qml.
"""
import os
import sys


def desktops():
    cur = os.environ.get("XDG_CURRENT_DESKTOP") or "Hyprland"
    return {d.strip().lower() for d in cur.split(":") if d.strip()}


def data_dirs():
    home = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    rest = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    return [home] + [d for d in rest.split(":") if d]


def read_entry(path):
    """Các khoá của nhóm [Desktop Entry] (bỏ qua bản dịch)."""
    keys, inside = {}, False
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                line = line.strip()
                if line.startswith("["):
                    if inside:
                        break
                    inside = line == "[Desktop Entry]"
                    continue
                if inside and "=" in line and not line.startswith("#"):
                    k, v = line.split("=", 1)
                    keys.setdefault(k.strip(), v.strip())
    except OSError:
        pass
    return keys


def as_set(v):
    return {x.strip().lower() for x in (v or "").split(";") if x.strip()}


def main():
    mine = desktops()
    seen = set()
    for base in data_dirs():
        root = os.path.join(base, "applications")
        if not os.path.isdir(root):
            continue
        for dirpath, _, files in os.walk(root, followlinks=True):
            for name in sorted(files):
                if not name.endswith(".desktop"):
                    continue
                path = os.path.join(dirpath, name)
                did = os.path.relpath(path, root).replace(os.sep, "-")[: -len(".desktop")]
                if did in seen:          # thư mục đứng trước (~/.local/share) thắng, như XDG
                    continue
                seen.add(did)
                e = read_entry(path)
                only, never = as_set(e.get("OnlyShowIn")), as_set(e.get("NotShowIn"))
                if (only and not (only & mine)) or (never & mine):
                    print(did)
    return 0


if __name__ == "__main__":
    sys.exit(main())
