#!/usr/bin/python3 -I
# Trình quản lý phiên tối giản cho Hyprland: nhận tên org.gnome.SessionManager trên session bus.
#
# Vì sao cần: App Store (GNOME Software 51) bấm "Cập nhật & Khởi động lại" thì đặt cờ cập nhật
# offline rồi gọi org.gnome.SessionManager.Reboot — với XDG_CURRENT_DESKTOP=Hyprland nó coi như
# GNOME và KHÔNG thử systemd-logind (src/gs-common.c, gs_utils_invoke_reboot_ready3_cb). Hyprland
# không có gnome-session → lời gọi lỗi "The name is not activatable" → App Store HUỶ cờ cập nhật,
# không khởi động lại, không báo gì. Các app khác (vd. hộp thoại "Restart" của vài app GTK) cũng
# gọi cùng giao diện này.
#
# Chỉ chạy trong session Hyprland (hypr/conf/autostart.lua), KHÔNG cài file D-Bus activation:
# GNOME đã có gnome-session thật, KDE dùng org.kde.Shutdown.
#
# Reboot/Shutdown → systemd-logind (interactive: polkit hỏi mật khẩu khi cần, vd. còn người
# dùng khác đăng nhập). App đang mở (Chrome, VS Code…) giữ inhibitor "delay" để kịp lưu.
# Logout → thoát Hyprland.
import subprocess
import sys

from gi.repository import Gio, GLib

BUS_NAME = "org.gnome.SessionManager"
PATH = "/org/gnome/SessionManager"
XML = """
<node>
  <interface name="org.gnome.SessionManager">
    <method name="Reboot"/>
    <method name="Shutdown"/>
    <method name="RequestReboot"/>
    <method name="RequestShutdown"/>
    <method name="Logout"><arg type="u" name="mode" direction="in"/></method>
    <method name="CanShutdown"><arg type="b" name="is_available" direction="out"/></method>
    <method name="CanRebootToFirmwareSetup"><arg type="b" name="is_available" direction="out"/></method>
    <method name="IsSessionRunning"><arg type="b" name="running" direction="out"/></method>
    <property name="SessionName" type="s" access="read"/>
    <property name="SessionIsActive" type="b" access="read"/>
  </interface>
</node>
"""


def logind(method):
    sysbus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
    sysbus.call_sync("org.freedesktop.login1", "/org/freedesktop/login1",
                     "org.freedesktop.login1.Manager", method,
                     GLib.Variant("(b)", (True,)), None, Gio.DBusCallFlags.NONE, -1, None)


def on_call(conn, sender, path, iface, method, params, inv):
    try:
        if method in ("Reboot", "RequestReboot"):
            print(f"session-manager: {method} từ {sender} → logind Reboot", flush=True)
            # trả lời trước: lời gọi logind có thể chờ polkit / inhibitor
            inv.return_value(None)
            GLib.idle_add(lambda: (logind("Reboot"), False)[1])
        elif method in ("Shutdown", "RequestShutdown"):
            print(f"session-manager: {method} từ {sender} → logind PowerOff", flush=True)
            inv.return_value(None)
            GLib.idle_add(lambda: (logind("PowerOff"), False)[1])
        elif method == "Logout":
            inv.return_value(None)
            subprocess.Popen(["hyprctl", "dispatch", "hl.dsp.exit()"])
        elif method in ("CanShutdown", "IsSessionRunning"):
            inv.return_value(GLib.Variant("(b)", (True,)))
        elif method == "CanRebootToFirmwareSetup":
            inv.return_value(GLib.Variant("(b)", (False,)))
        else:
            inv.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", method)
    except GLib.Error as e:
        print(f"session-manager: {method} lỗi: {e.message}", file=sys.stderr, flush=True)


def on_get(conn, sender, path, iface, prop):
    return {"SessionName": GLib.Variant("s", "hyprland"),
            "SessionIsActive": GLib.Variant("b", True)}.get(prop)


def on_bus(conn, name):
    node = Gio.DBusNodeInfo.new_for_xml(XML)
    conn.register_object(PATH, node.interfaces[0], on_call, on_get, None)


def on_lost(conn, name):
    # đã có trình quản lý phiên thật (gnome-session) → không chen vào
    print("session-manager: org.gnome.SessionManager đã có chủ, thoát", file=sys.stderr, flush=True)
    loop.quit()


loop = GLib.MainLoop()
Gio.bus_own_name(Gio.BusType.SESSION, BUS_NAME, Gio.BusNameOwnerFlags.DO_NOT_QUEUE, on_bus, None, on_lost)
loop.run()
