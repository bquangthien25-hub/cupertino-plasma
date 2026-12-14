pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Thông tin máy cho System Settings → Giới thiệu (đọc một lần khi cần).
Singleton {
    id: root
    property string fullName: ""
    property string host: ""
    property string model: ""
    property string cpu: ""
    property string gpu: ""
    property string memory: ""
    property string os: ""
    property string kernel: ""
    property string hyprland: ""
    property string disk: ""
    property string cupertino: ""
    property string vendor: ""       // "Lenovo"
    property string product: ""      // "Legion 5 15IAX10"
    property string inch: ""         // cỡ màn hình laptop (từ EDID)
    property bool laptop: false
    property string osName: ""
    property string osVersion: ""
    property bool loaded: false
    // "LENOVO" → "Lenovo", "ASUSTeK COMPUTER INC." → "ASUS"
    function prettyVendor(v) {
        v = (v || "").replace(/,? (Inc\.?|INC\.?|Corporation|CORPORATION|Co\., ?Ltd\.?|Ltd\.?|COMPUTER)\b/g, "").trim();
        if (/^ASUSTeK/i.test(v)) return "ASUS";
        if (/^Hewlett|^HP$/i.test(v)) return "HP";
        if (/^(MSI|Micro-Star)/i.test(v)) return "MSI";
        if (v.length > 3 && v === v.toUpperCase()) return v.charAt(0) + v.slice(1).toLowerCase();
        return v;
    }
    function load() { if (!proc.running) proc.running = true }
    Component.onCompleted: load()

    Process {
        id: proc
        command: ["sh", "-c", `
            echo "name=$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1)"
            echo "host=$(hostnamectl hostname 2>/dev/null || hostname)"
            v=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null); p=$(cat /sys/class/dmi/id/product_version 2>/dev/null)
            case "$p" in ""|*"System Version"*|*"To be filled"*|*"Default"*) p=$(cat /sys/class/dmi/id/product_name 2>/dev/null) ;; esac
            echo "model=$v $p"
            echo "vendor=$v"; echo "product=$p"
            echo "chassis=$(cat /sys/class/dmi/id/chassis_type 2>/dev/null)"
            echo "inch=$(for e in /sys/class/drm/card*-eDP-*/edid /sys/class/drm/card*-LVDS-*/edid; do [ -r "$e" ] && python3 -c 'import sys,math; e=open(sys.argv[1],"rb").read(); d=math.hypot(e[21],e[22])/2.54; print(round(d) if d > 5 else "")' "$e" && break; done 2>/dev/null)"
            echo "osname=$(. /etc/os-release; echo "$NAME")"
            echo "osver=$(. /etc/os-release; echo "$VERSION")"
            echo "cpu=$(sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo | head -1 | sed 's/(R)//g; s/(TM)//g; s/ CPU//; s/  */ /g')"
            echo "gpu=$(lspci 2>/dev/null | python3 -c '
import re, sys
out = []
for l in sys.stdin:
    m = re.search(r" (?:VGA compatible|3D|Display) controller: (.*)", l)
    if not m: continue
    d = re.sub(r" \\(rev .*\\)$", "", m.group(1))
    d = d.replace("Advanced Micro Devices, Inc. [AMD/ATI]", "AMD").replace(" Corporation", "")
    v = d.split(" ")[0]
    b = re.findall(r"\\[([^\\]]+)\\]", d)
    if b:
        name = b[-1] if b[-1].startswith(v) else v + " " + b[-1]
        if not re.search(r"\\d", b[-1]):   # vd. [Intel Graphics]: thêm tên thế hệ
            gen = re.sub(r"\\s*\\[[^\\]]*\\]", "", d)[len(v):].strip()
            if gen: name += " (" + gen + ")"
    else: name = d
    out.append(name)
print("|".join(out))')"
            echo "mem=$(awk '/MemTotal/ {g=$2/1024/1024; if (g > 3) g=int((g+1.99)/2)*2; printf "%.0f", g}' /proc/meminfo)"
            echo "os=$(. /etc/os-release; echo "$PRETTY_NAME")"
            echo "kernel=$(uname -r)"
            echo "hypr=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland \\([0-9.]*\\).*/\\1/p' | head -1)"
            echo "disk=$(df -h --output=avail,size / | tail -1 | awk '{print $1" / "$2}')"
            v=$(git -C "$HOME/.local/share/cupertino-plasma" describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null); echo "cup=\${v#v}"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1).trim(); }
                root.fullName = m.name || ""; root.host = m.host || ""; root.model = (m.model || "").trim();
                root.cpu = m.cpu || ""; root.gpu = m.gpu || ""; root.memory = m.mem ? m.mem + " GB" : "";
                root.os = m.os || ""; root.kernel = m.kernel || ""; root.hyprland = m.hypr || "";
                root.disk = m.disk || "";
                root.vendor = root.prettyVendor(m.vendor); root.product = m.product || ""; root.inch = m.inch || "";
                root.laptop = [8, 9, 10, 14, 30, 31, 32].indexOf(parseInt(m.chassis)) >= 0 || root.inch !== "";
                root.osName = m.osname || ""; root.osVersion = m.osver || ""; root.cupertino = m.cup || ""; root.loaded = true;
            }
        }
    }
}
