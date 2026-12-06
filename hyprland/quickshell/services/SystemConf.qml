pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Cài đặt hệ thống (chuột, touchpad, bàn phím, màn hình, phím tắt, ánh sáng đêm) —
// ~/.config/cupertino-plasma/system.conf, dạng khoá=giá trị. Ghi qua scripts/system-settings.sh
// (kiểm tra giá trị) rồi Hyprland áp dụng ngay (hypr/conf/user.lua). Không cần GNOME/KDE.
Singleton {
    id: root

    readonly property string script: Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts/system-settings.sh"
    property var values: ({})

    function get(key, def) { return values[key] !== undefined ? values[key] : def }
    function getBool(key, def) { const v = values[key]; return v === undefined ? def : v === "1" }
    function getNum(key, def) { const n = parseFloat(values[key]); return isNaN(n) ? def : n }

    function set(key, value) {
        const v = String(value);
        const copy = Object.assign({}, values); copy[key] = v; values = copy;   // cập nhật giao diện ngay
        Quickshell.execDetached([script, "set", key, v]);
    }
    // Thanh trượt: cập nhật giao diện ngay, ghi xuống (gọi script) khi ngừng kéo 250 ms
    property var pending: ({})
    function setSoon(key, value) {
        const copy = Object.assign({}, values); copy[key] = String(value); values = copy;
        pending[key] = String(value);
        flush.restart();
    }
    Timer {
        id: flush
        interval: 250
        onTriggered: {
            const p = root.pending; root.pending = {};
            for (const k in p) Quickshell.execDetached([root.script, "set", k, p[k]]);
        }
    }
    function unset(key) {
        const copy = Object.assign({}, values); delete copy[key]; values = copy;
        Quickshell.execDetached([script, "unset", key]);
    }
    // Tạm nhường mọi phím tắt Hyprland cho app Cài đặt (để ghi phím tắt mới)
    function record(on) { Quickshell.execDetached([script, "record", on ? "on" : "off"]) }

    function parse(text) {
        const out = {};
        for (const line of (text || "").split("\n")) {
            const i = line.indexOf("=");
            if (i > 0) out[line.slice(0, i)] = line.slice(i + 1);
        }
        values = out;
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/system.conf"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.parse(text())
        onLoadFailed: root.parse("")
    }
}
