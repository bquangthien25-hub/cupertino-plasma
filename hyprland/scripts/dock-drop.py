#!/usr/bin/python3 -I
# Kéo tệp thả vào Dock (Quickshell FloatingDock):
#   dock-drop.py open <desktop-id> URI…   mở các tệp bằng app đó (như thả lên icon app trên macOS)
#   dock-drop.py trash URI…               chuyển vào Thùng rác
#   dock-drop.py downloads URI…           chuyển vào thư mục Tải về
# Chỉ nhận tệp cục bộ (file://). Trả mã 1 nếu có tệp không xử lý được.
import os
import sys
import warnings

import gi
from gi.repository import Gio, GLib

warnings.filterwarnings("ignore", category=DeprecationWarning)
try:
    gi.require_version("GioUnix", "2.0")
    from gi.repository import GioUnix
    DesktopAppInfo = GioUnix.DesktopAppInfo
except (ValueError, ImportError):
    DesktopAppInfo = Gio.DesktopAppInfo


def files(uris):
    out = []
    for u in uris:
        f = Gio.File.new_for_uri(u) if "://" in u else Gio.File.new_for_path(u)
        if f.get_path() and os.path.exists(f.get_path()):
            out.append(f)
    return out


def downloads_dir():
    d = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD)
    return d or os.path.join(os.path.expanduser("~"), "Downloads")


def unique_dest(folder, name):
    base, ext = os.path.splitext(name)
    dest, i = os.path.join(folder, name), 2
    while os.path.exists(dest):
        dest = os.path.join(folder, f"{base} {i}{ext}")
        i += 1
    return dest


def main(argv):
    if len(argv) < 2:
        return 2
    cmd = argv[0]
    if cmd == "open" and len(argv) >= 3:
        app_id = argv[1] if argv[1].endswith(".desktop") else argv[1] + ".desktop"
        try:
            app = DesktopAppInfo.new(app_id)
        except TypeError:   # không có .desktop đó
            app = None
        fl = files(argv[2:])
        if not app or not fl:
            return 1
        ctx = Gio.AppLaunchContext()
        if app.supports_uris():
            app.launch_uris([f.get_uri() for f in fl], ctx)
        else:
            app.launch(fl, ctx)
        return 0
    fl = files(argv[1:])
    if not fl:
        return 1
    rc = 0
    for f in fl:
        try:
            if cmd == "trash":
                f.trash(None)
            elif cmd == "downloads":
                folder = downloads_dir()
                if os.path.dirname(f.get_path()) == folder:
                    continue
                f.move(Gio.File.new_for_path(unique_dest(folder, f.get_basename())), Gio.FileCopyFlags.NONE, None, None, None)
            else:
                return 2
        except GLib.Error as e:
            sys.stderr.write(f"dock-drop: {f.get_path()}: {e.message}\n")
            rc = 1
    return rc


sys.exit(main(sys.argv[1:]))
