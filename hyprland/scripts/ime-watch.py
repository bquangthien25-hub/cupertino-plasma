#!/usr/bin/python3 -I
# Chỉ báo E/V trên Menu Bar: theo dõi bộ gõ fcitx5 và in "E" hoặc "V" mỗi khi đổi.
# Chạy suốt một tiến trình, hỏi fcitx5 qua D-Bus ngay trong tiến trình (vài micro giây mỗi lần),
# thay cho việc mỗi giây bật sh + pgrep + fcitx5-remote. fcitx5 không phát tín hiệu khi đổi
# bộ gõ nên vẫn phải hỏi định kỳ, nhưng không còn tạo tiến trình mới.
# Không bao giờ tự khởi động fcitx5 (NO_AUTO_START): trên bus dùng chung với phiên KDE/GNOME,
# đánh thức fcitx5 sẽ chiếm bộ gõ của phiên đó.
import sys

from gi.repository import Gio, GLib

POLL_MS = 400
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
last = None


def current():
    try:
        r = bus.call_sync("org.fcitx.Fcitx5", "/controller", "org.fcitx.Fcitx.Controller1",
                          "CurrentInputMethod", None, GLib.VariantType("(s)"),
                          Gio.DBusCallFlags.NO_AUTO_START, 500, None)
        name = r.unpack()[0]
    except GLib.Error:
        name = ""   # fcitx5 chưa chạy / đang khởi động lại
    return "E" if name == "" or name.startswith("keyboard") else "V"


def tick():
    global last
    v = current()
    if v != last:
        last = v
        try:
            print(v, flush=True)
        except BrokenPipeError:   # Quickshell đã thoát
            loop.quit()
            return False
    return True


loop = GLib.MainLoop()
tick()
GLib.timeout_add(POLL_MS, tick)
try:
    loop.run()
except KeyboardInterrupt:
    sys.exit(0)
