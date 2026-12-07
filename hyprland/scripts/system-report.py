#!/usr/bin/python3 -I
# Cài đặt → Giới thiệu → Báo cáo hệ thống (thay kitty + fastfetch): in JSON
#   [{ "id": "hardware", "rows": [["key", "giá trị"], ...] }, ...]
# Khoá (key) là mã ổn định; Quickshell dịch sang tiếng Việt/Anh. Không cần root.
import json
import os
import platform
import re
import subprocess


def sh(cmd, timeout=5):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return r.stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


def gb(kib):
    return f"{kib / 1024 / 1024:.1f} GB"


def hardware():
    rows = []
    vendor, product = read("/sys/class/dmi/id/sys_vendor"), read("/sys/class/dmi/id/product_name")
    version = read("/sys/class/dmi/id/product_version")
    if vendor or product:
        rows.append(["model", " ".join(x for x in (vendor, product) if x)])
    if version and not re.search(r"System Version|To be filled|Default", version):
        rows.append(["model_id", version])
    serial = read("/sys/class/dmi/id/board_name")
    if serial:
        rows.append(["board", serial])
    bios = " ".join(x for x in (read("/sys/class/dmi/id/bios_version"), read("/sys/class/dmi/id/bios_date")) if x)
    if bios:
        rows.append(["firmware", bios])

    cpuinfo = read("/proc/cpuinfo")
    m = re.search(r"^model name\s*:\s*(.+)$", cpuinfo, re.M)
    if m:
        rows.append(["cpu", re.sub(r"\((R|TM)\)| CPU|\s+", lambda x: " " if x.group(0).strip() == "" else "", m.group(1)).strip()])
    threads = os.cpu_count() or 0
    cores = len(set(re.findall(r"^core id\s*:\s*(\d+)", cpuinfo, re.M))) or threads
    rows.append(["cores", f"{cores} / {threads}"])
    mx = read("/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq")
    if mx.isdigit():
        rows.append(["max_freq", f"{int(mx) / 1e6:.2f} GHz"])

    mem = dict(re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo"), re.M))
    if "MemTotal" in mem:
        rows.append(["memory", gb(int(mem["MemTotal"]))])
        rows.append(["memory_used", gb(int(mem["MemTotal"]) - int(mem.get("MemAvailable", 0)))])
    if int(mem.get("SwapTotal", 0)):
        rows.append(["swap", gb(int(mem["SwapTotal"]))])

    for line in sh(["lspci"]).splitlines():
        if re.search(r"VGA|3D controller|Display controller", line):
            rows.append(["gpu", re.sub(r"^[^:]*:[^:]*: | \(rev .*\)$|Corporation ", "", line)])
    return rows


def displays():
    rows = []
    try:
        mons = json.loads(sh(["hyprctl", "-j", "monitors"]) or "[]")
    except json.JSONDecodeError:
        mons = []
    for m in mons:
        desc = (m.get("make", "") + " " + m.get("model", "")).strip() or m.get("name", "")
        rows.append(["display", f"{m.get('name')} · {desc} · {m.get('width')}×{m.get('height')} @ "
                                f"{m.get('refreshRate', 0):.0f} Hz · ×{m.get('scale', 1):g}"])
    return rows


def power():
    rows = []
    base = "/sys/class/power_supply"
    for d in sorted(os.listdir(base)) if os.path.isdir(base) else []:
        p = os.path.join(base, d)
        if read(os.path.join(p, "type")) != "Battery":
            continue
        cap = read(os.path.join(p, "capacity"))
        rows.append(["battery", f"{d} · {cap}% · {read(os.path.join(p, 'status'))}"])
        full = read(os.path.join(p, "energy_full")) or read(os.path.join(p, "charge_full"))
        design = read(os.path.join(p, "energy_full_design")) or read(os.path.join(p, "charge_full_design"))
        if full.isdigit() and design.isdigit() and int(design):
            rows.append(["battery_health", f"{int(full) * 100 // int(design)}%"])
        cycles = read(os.path.join(p, "cycle_count"))
        if cycles.isdigit() and int(cycles):
            rows.append(["battery_cycles", cycles])
        model = " ".join(x for x in (read(os.path.join(p, "manufacturer")), read(os.path.join(p, "model_name"))) if x)
        if model:
            rows.append(["battery_model", model])
    return rows


def storage():
    rows = []
    try:
        lb = json.loads(sh(["lsblk", "-J", "-d", "-o", "NAME,MODEL,SIZE,ROTA,TYPE,TRAN"]) or "{}")
    except json.JSONDecodeError:
        lb = {}
    for d in lb.get("blockdevices", []):
        if d.get("type") != "disk" or d["name"].startswith(("zram", "loop")):
            continue
        kind = "NVMe" if d["name"].startswith("nvme") else ("HDD" if d.get("rota") else "SSD")
        tran = f" · {d['tran'].upper()}" if d.get("tran") and d["tran"] != "nvme" else ""
        rows.append(["disk", f"{(d.get('model') or d['name']).strip()} · {d.get('size')} · {kind}{tran}"])
    for line in sh(["df", "-h", "--output=target,fstype,size,used,avail", "/"]).splitlines()[1:]:
        f = line.split()
        if len(f) == 5:
            rows.append(["root_fs", f"{f[1]} · {f[3]} / {f[2]} · {f[4]} free"])
    return rows


def network():
    rows = []
    for line in sh(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]).splitlines():
        f = line.split(":")
        if len(f) < 4 or f[1] in ("loopback", "bridge", "tun", "wifi-p2p") or not f[0]:
            continue
        ip = ""
        if f[2].startswith("connected"):
            ip = sh(["nmcli", "-g", "IP4.ADDRESS", "device", "show", f[0]]).split("\n")[0].replace("\\", "")
        mac = read(f"/sys/class/net/{f[0]}/address")
        rows.append(["netdev", " · ".join(x for x in (f[0], f[1], f[3] or f[2], ip, mac) if x)])
    return rows


def software():
    osr = dict(re.findall(r'^(\w+)="?([^"\n]*)"?', read("/etc/os-release"), re.M))
    rows = [["os", osr.get("PRETTY_NAME", "Linux")], ["kernel", platform.release() + " (" + platform.machine() + ")"]]
    hv = sh(["hyprctl", "version"]).splitlines()
    if hv:
        rows.append(["desktop", "Hyprland " + (re.findall(r"Hyprland ([\d.]+)", hv[0]) or [""])[0]])
    qs = sh(["quickshell", "--version"])
    if qs:
        rows.append(["shell_ui", qs.splitlines()[0].split(",")[0]])
    rows.append(["host", platform.node()])
    rows.append(["user", os.environ.get("USER", "")])
    up = read("/proc/uptime").split()
    if up:
        s = int(float(up[0]))
        rows.append(["uptime", f"{s // 86400}d {s % 86400 // 3600}h {s % 3600 // 60}m"])
    n = sh(["rpm", "-qa"], 20).count("\n") + 1
    fp = len([x for x in sh(["flatpak", "list", "--app", "--columns=application"]).splitlines() if x])
    rows.append(["packages", f"{n} rpm · {fp} flatpak"])
    rows.append(["shell", os.path.basename(os.environ.get("SHELL", ""))])
    rows.append(["locale", os.environ.get("LANG", "")])
    sb = sh(["mokutil", "--sb-state"])
    if sb:
        rows.append(["secure_boot", "on" if "enabled" in sb else "off"])
    return rows


print(json.dumps([
    {"id": "hardware", "rows": hardware()},
    {"id": "displays", "rows": displays()},
    {"id": "storage", "rows": storage()},
    {"id": "power", "rows": power()},
    {"id": "network", "rows": network()},
    {"id": "software", "rows": software()},
], ensure_ascii=False))
