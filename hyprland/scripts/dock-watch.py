#!/usr/bin/python3 -I
# Dock: theo dõi Thùng rác (đầy/rỗng) và Tải về (12 tệp mới nhất cho icon Stack).
# Chờ sự kiện của hệ thống (inotify qua Gio.FileMonitor) thay vì hỏi 10 giây một lần: khi không
# có gì thay đổi thì không tốn CPU. Mỗi lần có thay đổi in một dòng JSON:
#   {"trashFull": true, "dl": [{"name", "mime", "path"}, …]}
import json
import os
import sys

from gi.repository import Gio, GLib

HOME = os.path.expanduser("~")
TRASH = os.path.join(GLib.get_user_data_dir(), "Trash", "files")
DL = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD)
if not DL or DL == HOME:
    DL = os.path.join(HOME, "Downloads")
COUNT = 12

last = None
pending = 0
monitors = []


def trash_full():
    try:
        with os.scandir(TRASH) as it:
            return next(it, None) is not None
    except OSError:
        return False


def downloads():
    try:
        with os.scandir(DL) as it:
            ents = [e for e in it if not e.name.startswith(".")]
    except OSError:
        return []
    def mtime(e):
        try:
            return e.stat().st_mtime
        except OSError:
            return 0
    ents.sort(key=mtime, reverse=True)
    out = []
    for e in ents[:COUNT]:
        try:
            info = Gio.File.new_for_path(e.path).query_info("standard::content-type", Gio.FileQueryInfoFlags.NONE, None)
            ct = info.get_content_type() or ""
            mime = Gio.content_type_get_mime_type(ct) or ct
        except GLib.Error:
            mime = ""
        if e.is_dir():
            mime = "inode/directory"
        out.append({"name": e.name, "mime": mime, "path": e.path})
    return out


def emit():
    global last, pending
    pending = 0
    state = json.dumps({"trashFull": trash_full(), "dl": downloads()}, ensure_ascii=False)
    if state != last:
        last = state
        try:
            print(state, flush=True)
        except BrokenPipeError:   # Quickshell đã thoát
            loop.quit()
    return False


def changed(*_):
    # gom nhiều sự kiện liền nhau (tải tệp ghi liên tục, xoá nhiều tệp) thành một lần đọc
    global pending
    if pending:
        GLib.source_remove(pending)
    pending = GLib.timeout_add(400, emit)


def watch(path):
    try:
        os.makedirs(path, exist_ok=True) if path == TRASH else None
        m = Gio.File.new_for_path(path).monitor_directory(Gio.FileMonitorFlags.WATCH_MOVES, None)
        m.connect("changed", changed)
        monitors.append(m)
    except (GLib.Error, OSError) as e:
        sys.stderr.write(f"dock-watch: {path}: {e}\n")


loop = GLib.MainLoop()
watch(TRASH)
watch(DL)
emit()
try:
    loop.run()
except KeyboardInterrupt:
    pass
