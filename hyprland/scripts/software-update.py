#!/usr/bin/python3 -I
# Cài đặt → Cài đặt chung → Cập nhật phần mềm (tự làm, không mở GNOME Software).
#
#   software-update.py list [--refresh]   JSON: { system: [...], apps: [...], held: [...], pending: bool }
#   software-update.py apps               cập nhật app Flatpak ngay (không cần khởi động lại)
#   software-update.py system             cập nhật gói hệ thống kiểu offline (như macOS):
#                                         tải về → khởi động lại → cài trước khi vào máy. Một lần
#                                         hỏi mật khẩu (polkit). Bộ Hyprland + Quickshell KHÔNG nâng
#                                         ở đây (dễ lệch cấu hình/plugin) — dùng `cupertino-update hyprland`.
#   software-update.py cancel             huỷ bản cập nhật offline đã tải (nếu có)
#
# Danh sách lấy từ PackageKit (đọc cache, không cần root, ~1 s; --refresh tải lại metadata).
import json
import os
import re
import subprocess
import sys

# Giữ khớp với STACK trong scripts/safe-update.sh
STACK = ["hyprland", "hyprland-devel", "hyprland-plugins", "hyprland-plugin-hyprbars", "hyprland-uwsm",
         "hyprland-guiutils", "hyprland-qt-support", "aquamarine", "hyprutils", "hyprlang", "hyprgraphics",
         "hyprcursor", "hyprwire", "hyprtoolkit", "hyprlock", "hypridle", "hyprpaper", "hyprpicker",
         "hyprpolkitagent", "xdg-desktop-portal-hyprland", "quickshell"]
LINE = re.compile(r"^(\S.*?)\s{2,}(\S+)\s+\((.+)\)\s*$")


def run(cmd, timeout=600):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    except (OSError, subprocess.TimeoutExpired):
        return None


def split_nevra(s):
    """tcpdump-14:4.99.7-1.fc45.x86_64 → (tcpdump, 14:4.99.7-1.fc45)"""
    base = s.rsplit(".", 1)[0]
    parts = base.rsplit("-", 2)
    if len(parts) < 3:
        return base, ""
    return parts[0], parts[1] + "-" + parts[2]


def system_updates():
    r = run(["pkcon", "-p", "get-updates"], 120)
    out, held = [], []
    for line in (r.stdout if r else "").splitlines():
        m = LINE.match(line)
        if not m:
            continue
        kind, nevra, repo = m.groups()
        name, ver = split_nevra(nevra)
        item = {"name": name, "version": ver, "kind": kind.strip().lower().replace(" ", "_"), "repo": repo}
        (held if name in STACK else out).append(item)
    return out, held


def app_updates():
    out = []
    for scope in ("--user", "--system"):
        r = run(["flatpak", "remote-ls", "--updates", scope, "--columns=application,name,version"], 120)
        for line in (r.stdout if r else "").splitlines():
            f = line.split("\t")
            if len(f) >= 2 and f[0]:
                out.append({"id": f[0], "name": f[1] or f[0], "version": f[2] if len(f) > 2 else "",
                            "scope": scope[2:]})
    return out


def pending():
    """Đã có bản cập nhật offline chờ khởi động lại (systemd system-update trigger)."""
    return os.path.lexists("/system-update")


cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
if cmd == "list":
    if "--refresh" in sys.argv:
        run(["pkcon", "-p", "refresh"], 600)
    system, held = system_updates()
    print(json.dumps({"system": system, "apps": app_updates(), "held": held, "pending": pending()}))
elif cmd == "apps":
    rc = 0
    for scope in ("--user", "--system"):
        r = run(["flatpak", "update", scope, "-y", "--noninteractive"], 3600)
        rc |= 0 if r and r.returncode == 0 else 1
        if r and r.returncode != 0:
            sys.stderr.write(r.stderr)
    sys.exit(rc)
elif cmd == "system":
    excl = "--exclude=" + ",".join(STACK)
    # một lần pkexec: tải + chuẩn bị giao dịch offline, rồi khởi động lại để cài
    script = f"dnf upgrade --offline --refresh -y --skip-broken {excl} && dnf offline reboot -y"
    r = subprocess.run(["pkexec", "/bin/sh", "-c", script])
    sys.exit(r.returncode)
elif cmd == "cancel":
    sys.exit(subprocess.run(["pkexec", "dnf", "offline", "clean", "-y"]).returncode)
else:
    sys.stderr.write("dùng: software-update.py list [--refresh] | apps | system | cancel\n")
    sys.exit(2)
