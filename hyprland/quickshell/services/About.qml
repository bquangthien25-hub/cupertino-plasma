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
    property bool loaded: false

    // Logo distro cho góc trái Menu Bar (glyph Nerd Font, đơn sắc theo màu chữ). Đọc ngay khi khởi
    // động (blockLoading) để logo không nhấp nháy. Distro lạ: thử ID_LIKE, rồi chim cánh cụt Tux.
    FileView { id: osRelease; path: "/etc/os-release"; blockLoading: true }
    function osField(k) {
        const m = (osRelease.text() || "").match(new RegExp("^" + k + "=\"?([^\"\\n]*)", "m"));
        return m ? m[1].toLowerCase() : "";
    }
    readonly property var distroGlyphs: ({
        fedora: 0xF30A, ubuntu: 0xF31B, arch: 0xF303, debian: 0xF306, opensuse: 0xF314,
        "opensuse-tumbleweed": 0xF314, "opensuse-leap": 0xF314, suse: 0xF314, nixos: 0xF313,
        manjaro: 0xF312, linuxmint: 0xF30E, centos: 0xF304, pop: 0xF32A
    })
    readonly property int logoGlyph: {
        const ids = [osField("ID")].concat(osField("ID_LIKE").split(" "));
        for (const id of ids) if (distroGlyphs[id]) return distroGlyphs[id];
        return 0xF17C;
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
            echo "cpu=$(sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo | head -1 | sed 's/(R)//g; s/(TM)//g; s/ CPU//; s/  */ /g')"
            echo "gpu=$(lspci 2>/dev/null | grep -Ei 'vga|3d controller' | sed 's/^[^:]*: [^:]*: //; s/Corporation //; s/ (rev.*//' | paste -sd '|')"
            echo "mem=$(awk '/MemTotal/ {printf "%.0f", $2/1024/1024}' /proc/meminfo)"
            echo "os=$(. /etc/os-release; echo "$PRETTY_NAME")"
            echo "kernel=$(uname -r)"
            echo "hypr=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland \\([0-9.]*\\).*/\\1/p' | head -1)"
            echo "disk=$(df -h --output=avail,size / | tail -1 | awk '{print $1" / "$2}')"
            echo "cup=$(git -C "$HOME/.local/share/cupertino-plasma" describe --tags --always 2>/dev/null)"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1).trim(); }
                root.fullName = m.name || ""; root.host = m.host || ""; root.model = (m.model || "").trim();
                root.cpu = m.cpu || ""; root.gpu = m.gpu || ""; root.memory = m.mem ? m.mem + " GB" : "";
                root.os = m.os || ""; root.kernel = m.kernel || ""; root.hyprland = m.hypr || "";
                root.disk = m.disk || ""; root.cupertino = m.cup || ""; root.loaded = true;
            }
        }
    }
}
