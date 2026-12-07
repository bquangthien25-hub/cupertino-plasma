#!/usr/bin/python3 -I
# Hộp thoại chọn tệp chuẩn của hệ thống (xdg-desktop-portal FileChooser) cho app Cài đặt —
# thay zenity. In đường dẫn tệp đã chọn; huỷ → không in gì, mã thoát 1.
#
#   pick-file.py "Tiêu đề" "Tên bộ lọc" "*.png" "*.jpg" ...
import os
import sys
from urllib.parse import unquote, urlparse

from gi.repository import Gio, GLib

title = sys.argv[1] if len(sys.argv) > 1 else ""
filter_name = sys.argv[2] if len(sys.argv) > 2 else ""
globs = sys.argv[3:]

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
loop = GLib.MainLoop()
result = {"code": 2, "path": ""}

token = f"cupertino{os.getpid()}"
sender = bus.get_unique_name()[1:].replace(".", "_")
handle = f"/org/freedesktop/portal/desktop/request/{sender}/{token}"


def on_response(conn, sender_name, path, iface, signal, params):
    code, res = params.unpack()
    uris = res.get("uris") or []
    result["code"] = code
    if code == 0 and uris:
        result["path"] = unquote(urlparse(uris[0]).path)
    loop.quit()


# đăng ký nghe Response TRƯỚC khi gọi (tránh lỡ tín hiệu)
bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response",
                     handle, None, Gio.DBusSignalFlags.NO_MATCH_RULE, on_response)
bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "AddMatch",
              GLib.Variant("(s)", (f"type='signal',interface='org.freedesktop.portal.Request',path='{handle}'",)),
              None, Gio.DBusCallFlags.NONE, -1, None)

opts = {"handle_token": GLib.Variant("s", token), "modal": GLib.Variant("b", True)}
if globs:
    flt = (filter_name or "Files", [(0, g) for g in globs])
    opts["filters"] = GLib.Variant("a(sa(us))", [flt])
    opts["current_filter"] = GLib.Variant("(sa(us))", flt)
try:
    bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                  "org.freedesktop.portal.FileChooser", "OpenFile",
                  GLib.Variant("(ssa{sv})", ("", title, opts)), None, Gio.DBusCallFlags.NONE, -1, None)
except GLib.Error as e:
    sys.stderr.write(f"pick-file: {e.message}\n")
    sys.exit(2)

loop.run()
if result["path"]:
    print(result["path"])
    sys.exit(0)
sys.exit(1)
