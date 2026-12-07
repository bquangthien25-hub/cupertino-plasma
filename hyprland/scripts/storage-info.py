#!/usr/bin/python3 -I
# Dữ liệu cho Cài đặt → Cài đặt chung → Dung lượng (thay baobab): in JSON
#   { disks: [{ dev, fs, mount, size, used, avail }],
#     categories: [{ id, size, path }] }   — byte; path = thư mục để "Hiện trong Tệp"
# Ổ hệ thống (/) chia theo nhóm kiểu macOS: Ứng dụng, Tài liệu, Ảnh, … , Hệ thống (phần còn lại).
# Thư mục home đo bằng du một lần (~1–2 s cho vài chục GB); không cần quyền root.
import json
import os
import subprocess

HOME = os.path.expanduser("~")


def du(paths):
    """Tổng byte của các đường dẫn tồn tại (không vượt sang ổ khác)."""
    paths = [p for p in paths if os.path.lexists(p)]
    if not paths:
        return 0
    r = subprocess.run(["du", "-sbc", "--one-file-system", "--", *paths],
                       capture_output=True, text=True)
    last = r.stdout.strip().splitlines()[-1:] or ["0"]
    try:
        return int(last[0].split()[0])
    except ValueError:
        return 0


def xdg(name, fallback):
    try:
        r = subprocess.run(["xdg-user-dir", name], capture_output=True, text=True, timeout=2)
        p = r.stdout.strip()
        if p and p != HOME:
            return p
    except (OSError, subprocess.TimeoutExpired):
        pass
    return os.path.join(HOME, fallback)


def disks():
    r = subprocess.run(["df", "-B1", "--output=source,fstype,size,used,avail,target",
                        "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "squashfs",
                        "-x", "overlay", "-x", "fuse.portal", "-x", "fuse.gvfsd-fuse"],
                       capture_output=True, text=True)
    out, seen = [], set()
    for line in r.stdout.splitlines()[1:]:
        f = line.split(None, 5)
        if len(f) < 6 or not f[0].startswith("/dev/"):
            continue
        mount = f[5]
        if mount.startswith(("/boot", "/var/lib/snapd", "/run/credentials")):
            continue
        if f[0] in seen:          # btrfs: / và /home cùng một ổ → chỉ tính một lần
            continue
        seen.add(f[0])
        out.append({"dev": f[0], "fs": f[1], "size": int(f[2]), "used": int(f[3]),
                    "avail": int(f[4]), "mount": mount})
    return out


def rpm_size():
    try:
        r = subprocess.run(["rpm", "-qa", "--qf", "%{SIZE}\n"], capture_output=True, text=True, timeout=20)
        return sum(int(x) for x in r.stdout.split() if x.isdigit())
    except (OSError, subprocess.TimeoutExpired):
        return 0


def home_groups():
    return [   # (id, [đường dẫn trong home], thư mục mở)
        ("documents", [xdg("DOCUMENTS", "Documents"), xdg("DESKTOP", "Desktop")], xdg("DOCUMENTS", "Documents")),
        ("downloads", [xdg("DOWNLOAD", "Downloads")], xdg("DOWNLOAD", "Downloads")),
        ("photos", [xdg("PICTURES", "Pictures")], xdg("PICTURES", "Pictures")),
        ("videos", [xdg("VIDEOS", "Videos")], xdg("VIDEOS", "Videos")),
        ("music", [xdg("MUSIC", "Music")], xdg("MUSIC", "Music")),
        ("developer", [os.path.join(HOME, p) for p in ("Projects", "dotfiles", ".cargo", ".rustup",
                                                         ".npm", ".m2", ".gradle", "go",
                                                         ".local/share/containers")],
         os.path.join(HOME, "Projects")),
        ("vms", [os.path.join(HOME, "VirtualBox VMs"), os.path.join(HOME, ".local/share/libvirt"),
                 os.path.join(HOME, ".local/share/gnome-boxes")], os.path.join(HOME, "VirtualBox VMs")),
        ("trash", [os.path.join(HOME, ".local/share/Trash")], "trash:///"),
        ("caches", [os.path.join(HOME, ".cache")], os.path.join(HOME, ".cache")),
    ]


FLATPAK_DATA = [os.path.join(HOME, ".var/app")]


def list_children(dirs, skip, nested=False):
    """Các mục con trực tiếp của dirs (kèm dung lượng). Mục chứa một đường dẫn trong `skip` (đã thuộc
    nhóm khác) thì mở vào trong và liệt kê tiếp phần còn lại thay vì tính trùng."""
    out = []
    for d in dirs:
        try:
            names = os.listdir(d)
        except OSError:
            continue
        for n in names:
            p = os.path.join(d, n)
            rp = os.path.realpath(p)
            if rp in skip or os.path.islink(p):
                continue
            if os.path.isdir(p) and any(x.startswith(rp + os.sep) for x in skip):
                out += list_children([p], skip, True)
                continue
            try:
                st = os.lstat(p)
            except OSError:
                continue
            isdir = os.path.isdir(p)
            out.append({"name": os.path.relpath(p, HOME) if nested else n,
                        "path": p, "dir": isdir, "mtime": int(st.st_mtime),
                        "size": du([p]) if isdir else st.st_size})
    return out


def list_category(cid):
    """Bảng chi tiết của một nhóm (bấm nhóm trong Cài đặt → Dung lượng): mục lớn nhất trước."""
    groups = home_groups()
    counted = [os.path.realpath(p) for _, paths, _ in groups for p in paths] + \
              [os.path.realpath(p) for p in FLATPAK_DATA]
    if cid == "other":
        items = list_children([HOME], set(counted))
    elif cid == "trash":
        items = list_children([os.path.join(HOME, ".local/share/Trash/files")], set())
    else:
        g = next((g for g in groups if g[0] == cid), None)
        if g is None:
            items = []
        else:
            dirs = [p for p in g[1] if os.path.isdir(p)]
            # nhóm gồm nhiều thư mục (Lập trình, Máy ảo, Tài liệu + Màn hình nền): tên kèm thư mục cha
            items = list_children(dirs, set()) if len(dirs) == 1 else \
                [dict(it, name=os.path.relpath(it["path"], HOME)) for it in list_children(dirs, set())]
    items = [it for it in items if it["size"] > 0]
    items.sort(key=lambda it: it["size"], reverse=True)
    print(json.dumps({"id": cid, "items": items[:300], "count": len(items)}))


def main():
    dl = disks()
    root = next((d for d in dl if d["mount"] == "/"), dl[0] if dl else None)
    home_total = du([HOME])

    groups = home_groups()
    cats, counted = [], 0
    seen = set()
    for gid, paths, open_path in groups:
        paths = [p for p in paths if os.path.realpath(p) not in seen]
        seen.update(os.path.realpath(p) for p in paths)
        size = du(paths)
        counted += size
        cats.append({"id": gid, "size": size, "path": open_path})

    apps = rpm_size() + du(["/var/lib/flatpak", os.path.join(HOME, ".local/share/flatpak"),
                            os.path.join(HOME, ".var/app")])
    # ~/.var/app (dữ liệu app Flatpak) nằm trong home → đã có trong home_total: trừ khỏi "khác"
    var_app = du(FLATPAK_DATA)
    other_home = max(0, home_total - counted - var_app)
    cats.insert(0, {"id": "apps", "size": apps, "path": ""})
    cats.append({"id": "other", "size": other_home, "path": HOME})
    if root:
        used_known = sum(c["size"] for c in cats)
        cats.append({"id": "system", "size": max(0, root["used"] - used_known), "path": ""})

    print(json.dumps({"disks": dl, "root": root["mount"] if root else "/", "categories": cats}))


import sys
if len(sys.argv) == 3 and sys.argv[1] == "--list":
    list_category(sys.argv[2])
else:
    main()
