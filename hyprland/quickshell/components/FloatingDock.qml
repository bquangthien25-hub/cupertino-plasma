import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.services

// Dock nổi macOS: [Ghim] | [Đang chạy] | [Downloads · Cửa sổ thu nhỏ · Thùng rác]
// Phóng to icon theo con trỏ, tự ẩn khi có cửa sổ chạm tới, hiện lại khi rê chuột xuống cạnh dưới.
PanelWindow {
    id: dock
    required property var modelData
    screen: modelData

    // ── Ứng dụng có sẵn để ghim (Prefs.defaultDockPins chọn mặc định; người dùng thêm / xoá bằng
    // chuột phải). ids: thử lần lượt các .desktop id; match: regex class cửa sổ Hyprland.
    readonly property var pinnedSpec: [
        { key: "finder",    name: "Finder",      ids: ["org.gnome.Nautilus", "thunar", "org.kde.dolphin", "nemo"], match: "nautilus|thunar|dolphin|nemo", icon: "system-file-manager" },
        { key: "launchpad", name: "Launchpad",   action: "launchpad", icon: "view-app-grid" },
        { key: "browser",   name: "",            ids: ["org.mozilla.firefox", "firefox", "brave-browser", "com.brave.Browser", "google-chrome", "chromium-browser"], match: "firefox|brave|chrom" },
        { key: "messages",  name: "",            ids: ["org.telegram.desktop", "vesktop", "discord", "com.discordapp.Discord", "signal-desktop", "org.signal.Signal"], match: "telegram|discord|vesktop|signal" },
        { key: "mail",      name: "Mail",        ids: ["org.mozilla.Thunderbird", "thunderbird", "net.thunderbird.Thunderbird", "org.gnome.Geary", "geary"], match: "thunderbird|geary" },
        { key: "maps",      name: "Maps",        ids: ["org.gnome.Maps"], match: "org\\.gnome\\.Maps" },
        { key: "photos",    name: "Photos",      ids: ["org.gnome.Loupe", "org.gnome.Shotwell", "shotwell"], match: "loupe|shotwell" },
        { key: "calendar",  name: "Calendar",    ids: ["org.gnome.Calendar"], match: "org\\.gnome\\.Calendar" },
        { key: "contacts",  name: "Contacts",    ids: ["org.gnome.Contacts"], match: "org\\.gnome\\.Contacts" },
        { key: "music",     name: "",            ids: ["spotify", "com.spotify.Client", "spotify-launcher", "org.gnome.Music", "io.bassi.Amberol", "org.gnome.Rhythmbox3", "rhythmbox", "org.gnome.Lollypop", "org.kde.elisa", "org.gnome.Decibels"], match: "spotify|music|amberol|rhythmbox|lollypop|elisa|decibels" },
        { key: "notes",     name: "Notes",       ids: ["org.gnome.TextEditor", "obsidian", "md.obsidian.Obsidian", "org.gnome.gedit"], match: "texteditor|obsidian|gedit" },
        { key: "office",    name: "",            ids: ["org.onlyoffice.desktopeditors", "onlyoffice-desktopeditors"], match: "onlyoffice|DesktopEditors" },
        { key: "appstore",  name: "App Store",   ids: ["org.gnome.Software"], match: "org\\.gnome\\.Software" },
        { key: "terminal",  name: "Terminal",    ids: ["kitty"], match: "^kitty$" },
        { key: "settings",  name: "System Settings", ids: ["org.gnome.Settings"], match: "^org\\.quickshell$|control-center|org\\.gnome\\.Settings", icon: "preferences-system",
          action: "settings" }
    ]

    anchors { bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    implicitHeight: dock.iconMax + bgHeight - dock.iconSize + Theme.dockMargin + 44
    color: "transparent"
    WlrLayershell.namespace: "quickshell:dock"
    WlrLayershell.layer: WlrLayer.Top

    readonly property int pad: 8
    // Màn hình hẹp: thu nhỏ đều cả dock cho vừa màn hình, kể cả lúc phóng to (như macOS).
    // Phần phóng to thêm ≈ 2.7 × (iconMax − icon) quanh con trỏ.
    readonly property int nIcons: items.filter(it => it.kind !== "sep").length
    readonly property real fit: {
        const avail = (screen ? screen.width : 1920) - 24 - pad * 2;
        const fixed = (items.length - nIcons) * sepWidth + (items.length - 1) * spacing;
        const need = nIcons * Theme.dockIcon + 2.7 * (Theme.dockIconMax - Theme.dockIcon);
        return Math.max(0.5, Math.min(1, (avail - fixed) / need));
    }
    readonly property int iconSize: Math.round(Theme.dockIcon * fit)
    readonly property int iconMax: Math.round(Theme.dockIconMax * fit)
    readonly property int bgHeight: dock.iconSize + pad * 2
    readonly property int spacing: 4
    readonly property int sepWidth: 17

    // ── Dữ liệu ──
    // Ghim: thứ tự & danh sách do người dùng chọn (Prefs.dockPins — chuột phải icon để Giữ / Xoá)
    function esc(t) { return t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") }
    readonly property var pinned: {
        DesktopEntries.applications.values.length; // phụ thuộc: cập nhật khi .desktop thay đổi
        const out = [];
        for (const key of Prefs.dockPins) {
            if (key.startsWith("app:")) {
                const entry = DesktopEntries.byId(key.slice(4));
                if (!entry || out.some(o => o.entryId === entry.id)) continue;
                const names = [entry.id, entry.id.split(".").pop()];
                if (entry.startupClass) names.push(entry.startupClass);
                out.push({ kind: "app", key: "pin:" + key, pinKey: key, name: entry.name, entryId: entry.id, icon: entry.icon,
                           match: "^(" + names.map(dock.esc).join("|") + ")$", action: "", cmd: null });
                continue;
            }
            const p = pinnedSpec.find(x => x.key === key);
            if (!p) continue;
            let entry = null;
            for (const id of (p.ids || [])) { entry = DesktopEntries.byId(id); if (entry) break; }
            if (!entry && !p.action && !p.cmd) continue;
            out.push({ kind: "app", key: "pin:" + p.key, pinKey: p.key, name: p.name || (entry ? entry.name : p.key),
                       entryId: entry ? entry.id : "", icon: p.icon || (entry ? entry.icon : ""),
                       match: p.match || "", action: p.action || "", cmd: p.cmd || null });
        }
        return out;
    }
    // desktop id → khoá ghim (Launchpad dùng để hiện "Thêm vào Dock" / "Xoá khỏi Dock")
    onPinnedChanged: publishPins()
    Component.onCompleted: publishPins()
    function publishPins() {
        const m = {};
        for (const p of pinned) if (p.entryId) m[p.entryId] = p.pinKey;
        ShellState.dockPinnedIds = m;
    }
    readonly property var running: {
        const pins = pinned.filter(p => p.match).map(p => new RegExp(p.match, "i"));
        const pinIds = pinned.map(p => p.entryId).filter(i => i);
        const seen = {};
        const out = [];
        for (const c of Apps.clients) {
            const cls = c.class || c.initialClass;
            if (!cls || seen[cls]) continue;
            if (c.workspace && c.workspace.id < 0 && c.workspace.name !== "special:minimized") continue;
            if (pins.some(r => r.test(cls))) continue;
            const e = Apps.entryFor(cls);
            if (e && pinIds.includes(e.id)) continue;
            seen[cls] = true;
            out.push({ kind: "app", key: "run:" + cls, pinKey: e ? "app:" + e.id : "", name: Apps.nameFor(cls),
                       entryId: e ? e.id : "", icon: "",
                       cls: cls, match: "^" + dock.esc(cls) + "$", action: "", cmd: null });
        }
        return out;
    }
    readonly property var items: {
        let arr = pinned.slice();
        if (running.length > 0) arr.push({ kind: "sep", key: "sep1" });
        arr = arr.concat(running);
        arr.push({ kind: "sep", key: "sep2" });
        arr.push({ kind: "downloads", key: "downloads", name: "Downloads" });
        for (const c of Apps.minimized)
            arr.push({ kind: "min", key: "min:" + c.address, name: c.title || c.class, cls: c.class, address: c.address });
        arr.push({ kind: "trash", key: "trash", name: Tr.t("Trash", "Thùng rác") });
        return arr;
    }

    // Vị trí tâm của từng ô ở trạng thái chưa phóng to → phóng to ổn định, không rung.
    readonly property var baseCenters: {
        const c = [];
        let x = 0;
        for (let i = 0; i < items.length; i++) {
            const w = items[i].kind === "sep" ? sepWidth : dock.iconSize;
            c.push(x + w / 2);
            x += w + spacing;
        }
        return c;
    }
    readonly property real baseWidth: items.length * spacing - spacing + items.reduce((a, it) => a + (it.kind === "sep" ? sepWidth : dock.iconSize), 0)
    // Phóng to bám con trỏ trực tiếp (không Behavior trên từng icon — animation khởi động
    // lại mỗi lần chuột nhích sẽ trễ & giật). Chỉ hệ số vào/ra (magnify) được animate.
    property real lastMouseX: -10000
    readonly property real mouseBaseX: lastMouseX - (width - baseWidth) / 2
    property real magnify: hover.hovered && Prefs.dockMagnification ? 1 : 0
    Behavior on magnify { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    function sizeAt(index) {
        const c = baseCenters[index];
        if (c === undefined) return dock.iconSize;
        const d = Math.abs(mouseBaseX - c) / (dock.iconSize * 2.6);
        if (d >= 1) return dock.iconSize;
        const f = (Math.cos(d * Math.PI) + 1) / 2;
        return dock.iconSize + (dock.iconMax - dock.iconSize) * f * magnify;
    }

    // ── Ô Dock cho hiệu ứng thu nhỏ / khôi phục cửa sổ (hypr/conf/windowfx.lua) ──
    // Toạ độ toàn cục (logic) của ô thứ i khi chưa phóng to.
    function slotRect(i) {
        const scr = dock.screen;
        const cx = scr.x + (dock.width - baseWidth) / 2 + baseCenters[i];
        const top = scr.y + scr.height - Theme.dockMargin - dock.pad - dock.iconSize;
        return [cx - dock.iconSize / 2, top, dock.iconSize, dock.iconSize];
    }
    readonly property bool primary: ShellState.focusedScreen === dock.screen
    readonly property var slotInfo: {
        const scr = dock.screen;
        if (!scr || dock.width <= 0) return null;
        // cửa sổ thu nhỏ kế tiếp chèn trước Thùng rác: ô của nó = chỗ Thùng rác, lệch nửa ô
        // sang trái vì cả hàng giãn ra và căn giữa lại
        const ti = items.findIndex(it => it.kind === "trash");
        const next = slotRect(ti);
        next[0] -= (dock.iconSize + dock.spacing) / 2;
        const mins = {};
        items.forEach((it, i) => { if (it.kind === "min") mins[it.address] = slotRect(i); });
        return { next: next, top: scr.y + scr.height - Theme.dockMargin - dock.bgHeight, mins: mins };
    }
    onSlotInfoChanged: pushSlot.restart()
    onPrimaryChanged: pushSlot.restart()
    Connections {
        target: Hyprland
        function onRawEvent(ev) { if (ev.name === "configreloaded") pushSlot.restart() }
    }
    Timer {
        id: pushSlot
        interval: 200
        onTriggered: {
            if (!dock.primary || !dock.slotInfo) return;
            ShellState.dockMinRects = dock.slotInfo.mins;
            const n = dock.slotInfo.next.map(v => Math.round(v));
            if (n.some(v => !isFinite(v)) || !isFinite(dock.slotInfo.top)) return;
            Quickshell.execDetached(["hyprctl", "eval", `cupertino_dock_slot(${n.join(", ")}, ${Math.round(dock.slotInfo.top)})`]);
        }
    }

    // ── Tự ẩn thông minh ──
    readonly property var hmon: Hyprland.monitorFor(screen)
    readonly property int wsId: hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : -1
    readonly property bool windowTouches: {
        const scr = dock.screen;
        if (!scr) return false;
        const top = scr.y + scr.height - Theme.dockMargin - bgHeight - 6;
        const left = scr.x + bg.x, right = left + bg.width;
        return Apps.visibleClients.some(c => c.workspace.id === wsId
            && c.at[1] + c.size[1] > top && c.at[0] < right && c.at[0] + c.size[0] > left);
    }
    property bool revealed: false
    readonly property bool popupOpen: downloadsPopup.visible
    readonly property bool hidden: windowTouches && !revealed && !popupOpen && !ShellState.launchpadOpen

    Timer { id: revealTimer; interval: 90; onTriggered: dock.revealed = true }
    Timer { id: hideTimer; interval: 450; onTriggered: dock.revealed = false }

    // Vùng nhận chuột: khi ẩn chỉ còn dải 2px ở cạnh dưới.
    mask: Region { item: dock.hidden ? trigger : hitArea }
    Item {
        id: trigger
        x: bg.x; width: bg.width
        anchors.bottom: parent.bottom
        height: 2
    }
    Item {
        id: hitArea
        x: bg.x; width: bg.width
        anchors.bottom: parent.bottom
        height: bgHeight + Theme.dockMargin + (hover.hovered ? dock.iconMax - dock.iconSize + 40 : 0)
    }

    Item {
        id: rootItem
        anchors.fill: parent
        HoverHandler {
            id: hover
            onPointChanged: if (hovered) dock.lastMouseX = point.position.x
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); if (!dock.revealed) revealTimer.restart(); }
                else { revealTimer.stop(); hideTimer.restart(); }
            }
        }

        // nền kính mờ
        Rectangle {
            id: bg
            readonly property real slide: dock.hidden ? dock.bgHeight + Theme.dockMargin + 6 : 0
            width: row.width + dock.pad * 2
            height: dock.bgHeight
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - Theme.dockMargin + slide
            Behavior on y { NumberAnimation { duration: Theme.animNormal + 60; easing.type: Easing.OutCubic } }
            radius: Theme.radiusPanel
            color: Theme.glass
            border.width: 1
            border.color: Theme.border
        }

        Row {
            id: row
            spacing: dock.spacing
            height: dock.iconMax
            anchors.horizontalCenter: bg.horizontalCenter
            y: bg.y + bg.height - dock.pad - height

            Repeater {
                model: ScriptModel { values: dock.items; objectProp: "key" }
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool isSep: modelData.kind === "sep"
                    width: isSep ? dock.sepWidth : icon.width
                    height: row.height

                    Rectangle {
                        visible: cell.isSep
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        width: 1
                        height: dock.iconSize - 8
                        color: Theme.separator
                    }

                    DockItem {
                        id: icon
                        visible: !cell.isSep
                        size: cell.isSep ? 0 : dock.sizeAt(cell.index)

                        readonly property var wins: cell.modelData.kind === "app" && cell.modelData.match
                            ? Apps.windowsOf(cell.modelData.match) : []
                        readonly property var entry: cell.modelData.entryId ? DesktopEntries.byId(cell.modelData.entryId) : null

                        label: cell.modelData.name || ""
                        running: wins.length > 0
                        dimmed: cell.modelData.kind === "min"
                        iconSource: {
                            const m = cell.modelData;
                            switch (m.kind) {
                            case "downloads": return Quickshell.iconPath("folder-download", "folder");
                            case "trash": return Quickshell.iconPath(trashFull ? "user-trash-full" : "user-trash", "user-trash");
                            case "min": return Apps.iconFor(m.cls);
                            default:
                                if (m.icon) return Quickshell.iconPath(m.icon, "application-x-executable");
                                return Apps.iconFor(m.cls);
                            }
                        }
                        badge: ""

                        onClicked: mouse => {
                            const m = cell.modelData;
                            if (mouse.button === Qt.RightButton && m.kind === "app") {
                                dockMenu.show(icon, m, wins, entry);
                                return;
                            }
                            if (m.kind === "downloads") { downloadsPopup.anchorItem = icon; downloadsPopup.toggle(); return; }
                            if (m.kind === "trash") {
                                if (mouse.button === Qt.RightButton) Quickshell.execDetached(["gio", "trash", "--empty"]);
                                else Quickshell.execDetached(["gio", "open", "trash:///"]);
                                trashCheck.running = true;
                                return;
                            }
                            if (m.kind === "min") {
                                const c = Apps.clients.find(x => x.address === m.address);
                                if (c) Apps.restore(c);
                                return;
                            }
                            if (m.action === "launchpad") { ShellState.toggleLaunchpad(); return; }
                            if (m.action === "settings") { ShellState.openSettings(""); return; }
                            const forceNew = mouse.button === Qt.MiddleButton;
                            if (!forceNew && Apps.activate(wins)) return;
                            if (m.cmd) Quickshell.execDetached(m.cmd);
                            else if (entry) entry.execute();
                            else if (m.cls) Quickshell.execDetached([m.cls.toLowerCase()]);
                            icon.bounce();
                        }
                    }
                }
            }
        }
    }

    // ── Menu chuột phải của icon app (như macOS: Tuỳ chọn › Giữ trong Dock / Xoá khỏi Dock, Thoát) ──
    PopupWindow {
        id: dockMenu
        property bool open: false
        property Item anchorItem: null
        property var item: ({})
        property var wins: []
        property var entry: null
        readonly property bool pinnedItem: (item.key || "").startsWith("pin:")
        function show(it, m, w, e) { anchorItem = it; item = m; wins = w; entry = e; open = true }
        visible: open
        color: "transparent"
        anchor.window: dock
        anchor.item: anchorItem
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.top: -6
        implicitWidth: 230
        implicitHeight: dmCol.implicitHeight + 10

        DeferredGrab {
            want: dockMenu.open
            windows: [dockMenu, dock]
            onCleared: dockMenu.open = false
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            border.width: 1
            border.color: Theme.border
            Column {
                id: dmCol
                y: 5
                width: parent.width
                // cửa sổ đang mở của app
                Repeater {
                    model: dockMenu.open ? dockMenu.wins.slice(0, 8) : []
                    MenuItem {
                        required property var modelData
                        text: modelData.title || dockMenu.item.name || ""
                        onTriggered: { dockMenu.open = false; Apps.focusAddress(modelData.address) }
                    }
                }
                MenuItem { separator: true; visible: dockMenu.wins.length > 0 }
                MenuItem {
                    visible: dockMenu.entry !== null
                    text: Tr.t("New Window", "Cửa sổ mới")
                    onTriggered: { dockMenu.open = false; if (dockMenu.entry) dockMenu.entry.execute() }
                }
                MenuItem {
                    visible: dockMenu.pinnedItem
                    text: Tr.t("Remove from Dock", "Xoá khỏi Dock")
                    onTriggered: { dockMenu.open = false; Prefs.unpinFromDock(dockMenu.item.pinKey) }
                }
                MenuItem {
                    visible: !dockMenu.pinnedItem && (dockMenu.item.pinKey || "") !== ""
                    text: Tr.t("Keep in Dock", "Giữ trong Dock")
                    onTriggered: { dockMenu.open = false; Prefs.pinToDock(dockMenu.item.pinKey) }
                }
                MenuItem { separator: true; visible: dockMenu.wins.length > 0 }
                MenuItem {
                    visible: dockMenu.wins.length > 0
                    text: Tr.t("Quit", "Thoát")
                    onTriggered: {
                        dockMenu.open = false;
                        for (const w of dockMenu.wins) Apps.dispatch(`hl.dsp.window.close({ window = "address:${w.address}" })`);
                    }
                }
            }
        }
    }

    // ── Thùng rác: đầy / rỗng ──
    property bool trashFull: false
    Process {
        id: trashCheck
        command: ["sh", "-c", "ls -A \"$HOME/.local/share/Trash/files\" 2>/dev/null | head -n1"]
        stdout: StdioCollector { onStreamFinished: dock.trashFull = text.trim() !== "" }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: trashCheck.running = true }

    // ── Downloads (lưới các file mới nhất) ──
    PopupWindow {
        id: downloadsPopup
        property Item anchorItem: null
        property var files: []
        function toggle() {
            if (visible) { visible = false; return; }
            listProc.running = true;
            visible = true;
        }
        visible: false
        color: "transparent"
        anchor.window: dock
        anchor.item: anchorItem
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.top: -12
        implicitWidth: 3 * 96 + 24
        implicitHeight: Math.max(1, Math.ceil(files.length / 3)) * 96 + 56

        DeferredGrab {
            want: downloadsPopup.visible
            windows: [downloadsPopup, dock]
            onCleared: downloadsPopup.visible = false
        }
        Process {
            id: listProc
            command: ["sh", "-c", "d=\"$(xdg-user-dir DOWNLOAD 2>/dev/null || echo $HOME/Downloads)\"; cd \"$d\" 2>/dev/null || exit 0; ls -t | head -n 12 | while IFS= read -r f; do printf '%s\\t%s\\t%s\\n' \"$f\" \"$(file -b --mime-type -- \"$f\")\" \"$d/$f\"; done"]
            stdout: StdioCollector {
                onStreamFinished: downloadsPopup.files = text.split("\n").filter(l => l).map(l => {
                    const p = l.split("\t");
                    return { name: p[0], mime: p[1], path: p[2] };
                })
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusPanel
            color: Theme.glassStrong
            border.width: 1
            border.color: Theme.border
            Text {
                textFormat: Text.PlainText
                x: 14; y: 10
                text: "Downloads"
                color: Theme.text
                font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
            }
            Text {
                textFormat: Text.PlainText
                anchors.right: parent.right; anchors.rightMargin: 14; y: 10
                text: Tr.t("Open in Finder ›", "Mở trong Finder ›")
                color: Theme.accent
                font.family: Theme.font; font.pixelSize: 12
                MouseArea {
                    anchors.fill: parent
                    onClicked: { downloadsPopup.visible = false; Quickshell.execDetached(["sh", "-c", "xdg-open \"$(xdg-user-dir DOWNLOAD)\""]) }
                }
            }
            Grid {
                x: 12; y: 40
                columns: 3
                Repeater {
                    model: downloadsPopup.files
                    delegate: Item {
                        required property var modelData
                        width: 96; height: 96
                        Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 10; color: fm.containsMouse ? Theme.hover : "transparent" }
                        IconImage {
                            width: 48; height: 48
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 10
                            source: modelData.mime === "inode/directory" ? Quickshell.iconPath("folder")
                                : Quickshell.iconPath((modelData.mime || "").replace("/", "-"), Quickshell.iconPath("text-x-generic"))
                        }
                        Text {
                            textFormat: Text.PlainText
                            width: parent.width - 8
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 62
                            text: modelData.name
                            color: Theme.text
                            font.family: Theme.font; font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideMiddle
                            maximumLineCount: 2
                            wrapMode: Text.WrapAnywhere
                        }
                        MouseArea {
                            id: fm
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { downloadsPopup.visible = false; Quickshell.execDetached(["xdg-open", modelData.path]) }
                        }
                    }
                }
            }
        }
    }
}
