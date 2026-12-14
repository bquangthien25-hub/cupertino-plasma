pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Distro đang chạy (đọc /etc/os-release) và logo của nó trong Nerd Font (nf-linux-*), cho logo trên Menu Bar.
Singleton {
    id: root
    property string id: ""
    property string like: ""
    property string name: ""
    FileView {
        path: "/etc/os-release"
        printErrors: false
        onLoaded: {
            const t = text();
            const get = k => { const m = t.match(new RegExp("^" + k + "=\"?([^\"\\n]*)\"?$", "m")); return m ? m[1] : "" };
            root.id = get("ID").toLowerCase();
            root.like = get("ID_LIKE").toLowerCase();
            root.name = get("NAME");
        }
    }
    // id → glyph (Nerd Font: nf-linux-*)
    readonly property var glyphs: ({
        fedora: 0xF30A, ubuntu: 0xF31B, debian: 0xF306, arch: 0xF303, archarm: 0xF303, manjaro: 0xF312,
        endeavouros: 0xF322, linuxmint: 0xF30E, pop: 0xF32A, opensuse: 0xF314, "opensuse-tumbleweed": 0xF314,
        "opensuse-leap": 0xF314, nixos: 0xF313, gentoo: 0xF30D, elementary: 0xF309, centos: 0xF304,
        rhel: 0xF316, rocky: 0xF32B, almalinux: 0xF31D, void: 0xF32E, zorin: 0xF32F, kali: 0xF327,
        alpine: 0xF300, slackware: 0xF318, mageia: 0xF310, garuda: 0xF337, nobara: 0xF380, bazzite: 0xF30A
    })
    readonly property int glyph: glyphs[id] !== undefined ? glyphs[id]
                               : (like.split(" ").map(l => glyphs[l]).find(g => g !== undefined) || 0xF31A)   // Tux
}
