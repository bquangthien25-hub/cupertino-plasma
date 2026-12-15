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
    // Cửa sổ của chính shell (class org.quickshell) là System Settings — không phải "app Quickshell"
    readonly property var classAlias: ({ "org.quickshell": "org.gnome.Settings" })
    function entryFor(cls) {
        if (!cls) return null;
        const a = classAlias[cls.toLowerCase()];
        if (a) { const e = DesktopEntries.byId(a); if (e) return e; }
        const id = idForClass(cls);
        if (id) { const e = DesktopEntries.byId(id); if (e) return e; }
        return DesktopEntries.heuristicLookup(cls);
    }
    function iconFor(cls, fallbackIcon) {
        const e = entryFor(cls);
        const name = e && e.icon ? e.icon : (cls ? cls.toLowerCase() : "");
        return Quickshell.iconPath(name, fallbackIcon || "application-x-executable");
    }
    function nameFor(cls) {
        if (cls === "org.gnome.NautilusPreviewer") return "Quick Look";
        const e = entryFor(cls);
        if (e && e.name) return e.name;
        if (!cls) return "";
        const last = cls.split(".").pop();
        return last.charAt(0).toUpperCase() + last.slice(1);
    }
    // ── Nhận diện app CHÍNH XÁC (Dock, chấm đang chạy, bảng chọn cửa sổ) ──
    // Một cửa sổ thuộc một .desktop khi class (hoặc initialClass) TRÙNG KHỚP — không phân biệt
    // hoa thường — với một trong các khoá của entry: id ("google-chrome", "org.mozilla.firefox"),
    // phần cuối id ("firefox") hoặc StartupWMClass. Không dùng regex / heuristic: "google-chrome"
    // không bao giờ khớp Firefox, Chrome PWA ("chrome-<id>-Default") không bị gộp vào Chrome.
    function classKeys(entry) {
        if (!entry) return [];
        const k = [entry.id, entry.id.split(".").pop()];
        if (entry.startupClass) k.push(entry.startupClass);
        for (const c in classAlias) if (classAlias[c] === entry.id) k.push(c);
        for (const c in flatpakByClass) if (flatpakByClass[c] === entry.id) k.push(c);
        return k.map(s => s.toLowerCase());
    }
    // class (chữ thường) → id .desktop; ưu tiên: trùng id > StartupWMClass > phần cuối id
    readonly property var classIndex: {
        const idx = {}, rank = {};
        for (const e of DesktopEntries.applications.values) {
            if (!e || !e.id || e.noDisplay) continue;
            const put = (k, r) => {
                if (!k) return;
                k = k.toLowerCase();
                if (rank[k] === undefined || r < rank[k]) { idx[k] = e.id; rank[k] = r; }
            };
            put(e.id, 0);
            put(e.startupClass, 1);
            put(e.id.split(".").pop(), 2);
        }
        for (const c in classAlias) if (DesktopEntries.byId(classAlias[c])) idx[c] = classAlias[c];
        return idx;
    }
    // Dự phòng 1 — bỏ hoa/thường, dấu cách, gạch nối, dấu chấm: cửa sổ "Minecraft Launcher" ↔
    // StartupWMClass=minecraft-launcher. Chỉ so cả chuỗi (không phải "chứa") nên không gộp nhầm app.
    function norm(s) { return (s || "").toLowerCase().replace(/[^a-z0-9]/g, "") }
    readonly property var normIndex: {
        const idx = {}, rank = {};
        for (const e of DesktopEntries.applications.values) {
            if (!e || !e.id || e.noDisplay) continue;
            const put = (k, r) => {
                k = norm(k);
                if (k.length < 3) return;
                if (rank[k] === undefined || r < rank[k]) { idx[k] = e.id; rank[k] = r; }
            };
            put(e.id, 0);
            put(e.startupClass, 1);
            put(e.id.split(".").pop(), 2);
            put(e.name, 3);
        }
        return idx;
    }
    // Dự phòng 2 — app Flatpak: systemd đặt mỗi app Flatpak trong scope riêng
    // "app-flatpak-<id>-<số>.scope" → biết chắc cửa sổ thuộc app nào dù class đặt tuỳ ý.
    // (Chỉ dùng scope Flatpak: app thường mở từ Terminal thừa hưởng scope của Terminal.)
    property var flatpakByClass: ({})      // class (chữ thường) → id .desktop
    function idForClass(cls) {
        if (!cls) return "";
        const lc = cls.toLowerCase();
        return classIndex[lc] || normIndex[norm(cls)] || flatpakByClass[lc] || "";
    }
    // Khoá nhóm của một cửa sổ: id .desktop nếu có, không thì "class:<class>"
    function appKeyFor(c) {
        const cls = (c.class || c.initialClass || "");
        const id = idForClass(c.class) || idForClass(c.initialClass);
        return id ? id : "class:" + cls;
    }
    // Cửa sổ thuộc Dock: ở Space thường hoặc đã thu nhỏ (special:minimized)
    function dockWindow(c) {
        return c.workspace && (c.workspace.id > 0 || c.workspace.name === "special:minimized") && c.mapped !== false;
    }
    function isMinimized(c) { return c.workspace && c.workspace.name === "special:minimized" }
    // Mọi cửa sổ của một .desktop (khớp chính xác theo classKeys)
    function windowsForEntry(entry) {
        if (!entry || !entry.id) return [];
        return clients.filter(c => dockWindow(c) && appKeyFor(c) === entry.id);
    }
    function activeWsId() { return Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1 }
    function activeAddress() {
        const a = clients.find(c => c.focusHistoryID === 0);
        return a ? a.address : "";
    }
    // Kéo cửa sổ về Space hiện tại (thu nhỏ → nở ra từ Dock) rồi focus
    function bringHere(c) {
        if (!/^0x[0-9a-fA-F]+$/.test(c.address)) return;
        if (isMinimized(c)) { restore(c); return; }
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_bring("${c.address}")`]);
    }
    function minimizeAddress(addr) {
        if (!/^0x[0-9a-fA-F]+$/.test(addr)) return;
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_minimize_addr("${addr}")`]);
    }
    // Bấm trái icon Dock, theo số cửa sổ của app:
    //   0 → "launch" (Dock mở app + nảy) · ≥2 → "picker" (Dock hiện bảng chọn cửa sổ)
    //   1 → đã thu nhỏ / ở Space khác: kéo về đây + focus; ở đây nhưng bị che: focus + đưa lên;
    //       đang focus sẵn: thu nhỏ xuống Dock.
    function dockClick(wins) {
        if (!wins || wins.length === 0) return "launch";
        if (wins.length >= 2) return "picker";
        const w = wins[0];
        if (isMinimized(w) || w.workspace.id !== activeWsId()) bringHere(w);
        else if (w.address === activeAddress()) minimizeAddress(w.address);
        else focusAddress(w.address);
        return "done";
    }

    // Cửa sổ thuộc một nhóm class (regex, không phân biệt hoa thường)
    function windowsOf(re) {
        const r = new RegExp(re, "i");
        return clients.filter(c => c.workspace && c.workspace.id !== -99 && (r.test(c.class) || r.test(c.initialClass)));
    }

    // ── Điều khiển cửa sổ ──
    function dispatch(lua) { Hyprland.dispatch(lua) }
    function focusAddress(addr) {
        if (!/^0x[0-9a-fA-F]+$/.test(addr)) return;
        // windowfx.lua: focus + đưa lên trên, tự thử lại nếu lớp phủ (Mission Control) còn giữ bàn phím
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_focus("${addr}")`]);
    }
    // Khôi phục cửa sổ đã thu nhỏ: nở ra từ ô của nó trên Dock (hypr/conf/windowfx.lua)
    function restore(c) {
        if (!/^0x[0-9a-fA-F]+$/.test(c.address)) return;
        const r = ShellState.dockMinRects ? ShellState.dockMinRects[c.address] : null;
        const args = r ? ", " + r.map(v => Math.round(v)).join(", ") : "";
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_restore("${c.address}"${args})`]);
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
    // Mở tệp / thư mục và đưa cửa sổ app lên trước (scripts/open-front.sh): app đang chạy mở tệp
    // trong cửa sổ cũ mà Wayland không cho tự lên trước → trông như bấm không ăn
    readonly property string openFrontScript: Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts/open-front.sh"
    function openPath(path) { Quickshell.execDetached([openFrontScript, "--", "xdg-open", path]) }
    function showInFinder(path) {
        Quickshell.execDetached([openFrontScript, "--class", "org.gnome.Nautilus", "--", "nautilus", "--select", path]);
    }
    function openFolder(path) {
        Quickshell.execDetached([openFrontScript, "--class", "org.gnome.Nautilus", "--", "xdg-open", path]);
    }
    // Mở app như macOS (Launchpad, Spotlight, widget): đang chạy → đưa cửa sổ lên trước
    // (đã thu nhỏ thì khôi phục) thay vì mở thêm cửa sổ mới; chưa chạy → khởi động
    function open(entry) {
        if (!entry) return;
        NewApps.seen(entry.id);
        if (!activate(windowsForEntry(entry))) entry.execute();
    }

    function refresh() { if (!proc.running) proc.running = true; else pending = true }
    property bool pending: false

    Process {
        id: proc
        // danh sách cửa sổ, rồi (sau dấu \x1e) "pid cgroup" của từng tiến trình — xem flatpakByClass
        command: ["sh", "-c", "j=$(hyprctl clients -j) || exit 1; printf '%s\\n\\036\\n' \"$j\"; " +
                  "for p in $(printf '%s' \"$j\" | sed -n 's/.*\"pid\": *\\([0-9][0-9]*\\).*/\\1/p' | sort -u); do " +
                  "printf '%s %s\\n' \"$p\" \"$(cut -d: -f3- /proc/$p/cgroup 2>/dev/null | head -n1)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\x1e");
                let list = null;
                try { list = JSON.parse(parts[0]); } catch (e) { console.warn("hyprctl clients:", e); }
                if (list) {
                    const unit = {};
                    for (const l of (parts[1] || "").split("\n")) {
                        const m = l.match(/^(\d+) .*\/app-flatpak-(.+)-\d+\.scope$/);
                        if (m) unit[m[1]] = m[2];
                    }
                    const fp = {};
                    for (const c of list) {
                        const id = unit[String(c.pid)];
                        if (!id || !DesktopEntries.byId(id)) continue;
                        for (const k of [c.class, c.initialClass]) if (k) fp[k.toLowerCase()] = id;
                    }
                    root.flatpakByClass = fp;
                    root.clients = list;
                }
                if (root.pending) { root.pending = false; debounce.restart(); }
            }
        }
    }
    Timer { id: debounce; interval: 120; onTriggered: root.refresh() }
    // Sự kiện Hyprland (bên dưới) đã cập nhật tức thì; hỏi định kỳ chỉ để phòng sự kiện bị lỡ
    Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name;
            if (n.includes("window") || n.includes("workspace") || n === "activespecial" || n === "fullscreen" || n === "changefloatingmode")
                debounce.restart();
        }
    }
}
