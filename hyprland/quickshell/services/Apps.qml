pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Danh sách cửa sổ Hyprland (hyprctl clients -j) + tra cứu .desktop / icon.
// Hyprland 0.57 dùng Lua: lệnh dispatch là biểu thức hl.dsp.* (xem CLAUDE.md §4).
Singleton {
    id: root

    property var clients: []            // object JSON của hyprctl
    readonly property var minimized: clients.filter(c => c.workspace && c.workspace.name === "special:minimized")
    readonly property var visibleClients: clients.filter(c => c.workspace && c.workspace.id > 0 && c.mapped !== false)

    // ── Tra cứu ứng dụng ──
    function entryFor(cls) {
        if (!cls) return null;
        return DesktopEntries.heuristicLookup(cls);
    }
    function iconFor(cls, fallbackIcon) {
        const e = entryFor(cls);
        const name = e && e.icon ? e.icon : (cls ? cls.toLowerCase() : "");
        return Quickshell.iconPath(name, fallbackIcon || "application-x-executable");
    }
    function nameFor(cls) {
        const e = entryFor(cls);
        if (e && e.name) return e.name;
        if (!cls) return "";
        const last = cls.split(".").pop();
        return last.charAt(0).toUpperCase() + last.slice(1);
    }
    // Cửa sổ thuộc một nhóm class (regex, không phân biệt hoa thường)
    function windowsOf(re) {
        const r = new RegExp(re, "i");
        return clients.filter(c => c.workspace && c.workspace.id !== -99 && (r.test(c.class) || r.test(c.initialClass)));
    }

    // ── Điều khiển cửa sổ ──
    function dispatch(lua) { Hyprland.dispatch(lua) }
    function focusAddress(addr) {
        dispatch(`hl.dsp.focus({ window = "address:${addr}" })`);
    }
    function restore(c) {
        const ws = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
        dispatch(`hl.dsp.window.move({ workspace = ${ws}, window = "address:${c.address}" })`);
        focusAddress(c.address);
    }
    // Bấm icon Dock: chưa focus → focus cửa sổ gần nhất; đang focus → xoay vòng; đã ẩn → khôi phục
    function activate(wins) {
        if (!wins || wins.length === 0) return false;
        const sorted = wins.slice().sort((a, b) => a.focusHistoryID - b.focusHistoryID);
        const active = Hyprland.activeToplevel;
        const activeAddr = active && active.lastIpcObject ? active.lastIpcObject.address : "";
        let target = sorted[0];
        if (sorted.length > 1 && sorted.some(w => w.address === activeAddr))
            target = sorted[sorted.length - 1];
        if (target.workspace.name === "special:minimized") restore(target);
        else focusAddress(target.address);
        return true;
    }
    function launch(entry) { if (entry) entry.execute() }

    function refresh() { if (!proc.running) proc.running = true; else pending = true }
    property bool pending: false

    Process {
        id: proc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.clients = JSON.parse(text); } catch (e) { console.warn("hyprctl clients:", e); }
                if (root.pending) { root.pending = false; debounce.restart(); }
            }
        }
    }
    Timer { id: debounce; interval: 120; onTriggered: root.refresh() }
    Timer { interval: 4000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name;
            if (n.includes("window") || n.includes("workspace") || n === "activespecial" || n === "fullscreen" || n === "changefloatingmode")
                debounce.restart();
        }
    }
}
