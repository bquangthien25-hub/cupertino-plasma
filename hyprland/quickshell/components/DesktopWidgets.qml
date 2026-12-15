import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services

// Widget trên màn hình nền kiểu macOS Sonoma: nằm trên hình nền, dưới mọi cửa sổ (layer Bottom).
// Xếp theo lưới 180px (ô 164 + khe 16): nhỏ 1×1, vừa 2×1, lớn 2×2. Lưu ở ~/.config/cupertino-plasma/widgets.json.
// Sửa widget (chuột phải → Sửa widget…, hoặc quickshell ipc call widgets edit): kéo để dời, kéo góc để đổi cỡ,
// "−" để gỡ, bảng bên dưới để thêm. Tắt hẳn: System Settings → Desktop & Dock.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    // Chỉ ở màn hình chính (màn hình đầu tiên)
    visible: Prefs.desktopWidgets && Quickshell.screens.length > 0
             && Quickshell.screens[0].name === modelData.name

    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:desktopwidgets"
    WlrLayershell.layer: WlrLayer.Bottom
    // Ghi chú / Lời nhắc cần bàn phím: OnDemand = bấm vào widget mới lấy focus. Chỉ khi chuột còn ở trên
    // widget: rời sang cửa sổ thì nhả, không thì bấm lại cửa sổ cũ vẫn không gõ được (xem DesktopIcons.qml).
    WlrLayershell.keyboardFocus: editing || (hasTextWidget && hover.hovered) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    HoverHandler { id: hover }

    readonly property bool editing: ShellState.widgetEdit && visible
    // Chuột chỉ bắt ở widget (bấm chỗ trống xuyên xuống icon / hình nền); khi sửa thì bắt cả màn hình
    mask: Region { item: win.editing ? fullArea : null; regions: win.editing ? [] : win.regs }
    property var regs: []
    function refreshRegs() {
        const r = [];
        for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (it) r.push(it.reg); }
        regs = r;
    }
    Item { id: fullArea; anchors.fill: parent }

    // ── Lưới ──
    readonly property int pitch: 180
    readonly property int cell: 164
    readonly property int x0: 22
    readonly property int y0: Theme.barHeight + 18
    readonly property int cols: Math.max(2, Math.floor((width - 2 * x0 + 16) / pitch))
    readonly property int rows: Math.max(2, Math.floor((height - y0 - 110 + 16) / pitch))
    readonly property var spans: ({ s: [1, 1], m: [2, 1], l: [2, 2] })
    readonly property var sizeName: ({ s: "small", m: "medium", l: "large" })

    // Loại widget: cỡ cho phép, tên, biểu tượng (bảng thêm widget)
    readonly property var types: ({
        clock:     { sizes: ["s"], en: "Clock", vi: "Đồng hồ", glyph: 0xF0150 },
        calendar:  { sizes: ["s"], en: "Calendar", vi: "Lịch", glyph: 0xF00ED },
        weather:   { sizes: ["s", "m"], en: "Weather", vi: "Thời tiết", glyph: 0xF0599 },
        battery:   { sizes: ["s"], en: "Batteries", vi: "Pin", glyph: 0xF0079 },
        music:     { sizes: ["m", "l"], en: "Now Playing", vi: "Đang phát", glyph: 0xF075A },
        notes:     { sizes: ["s", "m", "l"], en: "Notes", vi: "Ghi chú", glyph: 0xF039A },
        reminders: { sizes: ["s", "m", "l"], en: "Reminders", vi: "Lời nhắc", glyph: 0xF0C52 },
        photo:     { sizes: ["s", "m", "l"], en: "Photo", vi: "Ảnh", glyph: 0xF02E9 },
        stocks:    { sizes: ["s", "m"], en: "Stocks", vi: "Chứng khoán", glyph: 0xF0128 },
        alarms:    { sizes: ["s", "m"], en: "Alarms", vi: "Báo thức", glyph: 0xF0020 }
    })
    readonly property var typeOrder: ["clock", "calendar", "weather", "music", "notes", "reminders", "photo", "stocks", "alarms", "battery"]
    readonly property var defaultLayout: [
        { id: "w1", type: "clock", size: "s", col: 0, row: 0 },
        { id: "w2", type: "calendar", size: "s", col: 1, row: 0 },
        { id: "w3", type: "music", size: "m", col: 0, row: 1 },
        { id: "w4", type: "weather", size: "m", col: 0, row: 2 },
        { id: "w5", type: "battery", size: "s", col: 0, row: 3 }
    ]

    // ── Bố cục: ids (thứ tự, đổi khi thêm / gỡ) và entries (vị trí, cỡ, dữ liệu) ──
    property var ids: []
    property var entries: ({})
    readonly property bool hasTextWidget: ids.some(i => entries[i] && (entries[i].type === "notes" || entries[i].type === "reminders"))
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/widgets.json"
        printErrors: false
        onLoaded: {
            let list = null;
            try { list = JSON.parse(text()); } catch (e) {}
            win.apply(Array.isArray(list) ? list : win.defaultLayout);
        }
        onLoadFailed: win.apply(win.defaultLayout)
    }
    function apply(list) {
        const e = {};
        for (const w of list) if (types[w.type] && w.id) e[w.id] = Object.assign({ data: {} }, w);
        entries = e;
        ids = list.filter(w => e[w.id]).map(w => w.id);
    }
    function save() {
        Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.config/cupertino-plasma"]);
        store.setText(JSON.stringify(ids.map(i => entries[i]), null, 1));
    }
    function patch(id, changes) {
        const e = Object.assign({}, entries);
        e[id] = Object.assign({}, e[id], changes);
        entries = e;
        save();
    }
    function removeWidget(id) {
        ids = ids.filter(i => i !== id);
        const e = Object.assign({}, entries);
        delete e[id];
        entries = e;
        save();
    }
    // Ô trống đầu tiên cho widget cỡ sz (quét theo cột như macOS: trên xuống, trái sang)
    function fits(id, col, row, sz) {
        const [w, h] = spans[sz];
        if (col < 0 || row < 0 || col + w > cols || row + h > rows) return false;
        for (const o of ids) {
            if (o === id) continue;
            const q = entries[o], [qw, qh] = spans[q.size];
            if (col < q.col + qw && q.col < col + w && row < q.row + qh && q.row < row + h) return false;
        }
        return true;
    }
    function addWidget(type) {
        const sz = types[type].sizes.includes("s") ? "s" : types[type].sizes[0];
        for (let c = 0; c < cols; c++)
            for (let r = 0; r < rows; r++)
                if (fits("", c, r, sz)) {
                    const id = "w" + Date.now();
                    const e = Object.assign({}, entries);
                    e[id] = { id: id, type: type, size: sz, col: c, row: r, data: {} };
                    entries = e;
                    ids = ids.concat([id]);
                    save();
                    return;
                }
        Quickshell.execDetached(["notify-send", "-a", Tr.t("Widgets", "Widget"), Tr.t("No room for another widget", "Hết chỗ cho widget mới")]);
    }
    function resize(id, sz) {
        const q = entries[id];
        if (q.size === sz || !types[q.type].sizes.includes(sz)) return;
        if (fits(id, q.col, q.row, sz)) { patch(id, { size: sz }); return; }
        // không vừa chỗ cũ: tìm chỗ khác
        for (let c = 0; c < cols; c++)
            for (let r = 0; r < rows; r++)
                if (fits(id, c, r, sz)) { patch(id, { size: sz, col: c, row: r }); return; }
    }

    // Bấm widget = mở app tương ứng (như macOS). App chưa cài thì mở trang Cài đặt gần nhất.
    function openApp(ids, pane) {
        menu.visible = false;
        for (const id of ids) {
            const e = DesktopEntries.byId(id);
            if (e) { Apps.open(e); return; }
        }
        if (pane) ShellState.openSettings(pane);
    }
    function showMenu(slot, x, y) {
        const p = slot.mapToItem(fullArea, x, y);
        menu.target = slot.wid;
        menu.at = Qt.point(p.x, p.y);
        menu.visible = true;
    }
    function stopTextEditing() {
        for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (it && it.widget && it.widget.stopEditing) it.widget.stopEditing();
        }
    }
    onEditingChanged: if (editing) stopTextEditing()
    Connections { target: ShellState; function onWidgetAddRequested(type) { if (win.visible && win.types[type]) win.addWidget(type) } }

    // Chọn ảnh (widget Ảnh) / sửa mã (Chứng khoán) bằng hộp thoại zenity
    Process {
        id: picker
        property string wid: ""
        property string kind: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim();
                if (v === "" || !win.entries[picker.wid]) return;
                const d = Object.assign({}, win.entries[picker.wid].data);
                if (picker.kind === "photo") d.path = v;
                else d.symbols = v.split(/[\s,]+/).filter(s => s !== "").map(s => s.toUpperCase()).slice(0, 7);
                win.patch(picker.wid, { data: d });
            }
        }
    }
    function pickPhoto(id) {
        if (picker.running) return;
        picker.wid = id; picker.kind = "photo";
        picker.command = ["zenity", "--file-selection", "--title=" + Tr.t("Choose a Photo", "Chọn ảnh"),
                          "--filename=" + Quickshell.env("HOME") + "/Pictures/",
                          "--file-filter=" + Tr.t("Images", "Ảnh") + " | *.jpg *.jpeg *.png *.webp *.gif *.bmp *.avif *.heic *.JPG *.JPEG *.PNG"];
        picker.running = true;
    }
    function editSymbols(id) {
        if (picker.running) return;
        const cur = (entries[id].data.symbols || ["AAPL", "^GSPC", "BTC-USD"]).join(" ");
        picker.wid = id; picker.kind = "stocks";
        picker.command = ["zenity", "--entry", "--title=" + Tr.t("Stocks", "Chứng khoán"),
                          "--text=" + Tr.t("Ticker symbols (Yahoo Finance), separated by spaces:", "Mã (theo Yahoo Finance), cách nhau bằng dấu cách:"),
                          "--entry-text=" + cur];
        picker.running = true;
    }

    // Bấm chỗ trống khi đang sửa = xong
    MouseArea {
        anchors.fill: parent
        enabled: win.editing
        onClicked: ShellState.widgetEdit = false
    }
    Rectangle {   // phủ mờ khi sửa, như macOS
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.18)
        opacity: win.editing ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
    }
    Item {   // Esc thoát chế độ sửa
        focus: win.editing
        Keys.onEscapePressed: ShellState.widgetEdit = false
    }

    // ── Widget ──
    Repeater {
        id: rep
        model: win.ids
        onItemAdded: Qt.callLater(win.refreshRegs)
        onItemRemoved: Qt.callLater(win.refreshRegs)

        delegate: Item {
            id: slot
            required property string modelData
            readonly property string wid: modelData
            readonly property var entry: win.entries[wid] || { type: "clock", size: "s", col: 0, row: 0, data: {} }
            readonly property var span: win.spans[entry.size] || [1, 1]
            readonly property alias widget: ld.item
            property Region reg: Region { item: slot.shown ? slot : null }
            readonly property bool shown: ld.item !== null && ld.item.visible
            property bool dragging: false

            x: win.x0 + entry.col * win.pitch
            y: win.y0 + entry.row * win.pitch
            width: span[0] * win.pitch - 16
            height: span[1] * win.pitch - 16
            z: dragging ? 10 : 0
            Behavior on x { enabled: !slot.dragging; NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !slot.dragging; NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

            Loader {
                id: ld
                sourceComponent: ({ clock: cClock, calendar: cCal, weather: cWeather, battery: cBat, music: cMusic,
                                    notes: cNotes, reminders: cRem, photo: cPhoto, stocks: cStocks, alarms: cAlarms })[slot.entry.type]
                scale: slot.dragging ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: 120 } }
            }
            readonly property string sz: win.sizeName[entry.size] || "small"
            function ctx(x, y) { win.showMenu(slot, x, y) }
            function save(d) { win.patch(slot.wid, { data: d }) }

            Component { id: cClock; ClockWidget { onClicked: ShellState.openClock("world"); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cCal; CalendarWidget { onClicked: win.openApp(["org.gnome.Calendar"], "general"); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cWeather; WeatherWidget { size: slot.sz; onClicked: win.openApp(["org.gnome.Weather"], "desktop"); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cBat; BatteryWidget { onClicked: { menu.visible = false; ShellState.openSettings("battery") } onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cMusic; NowPlayingWidget { size: slot.sz; onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cNotes; NotesWidget { size: slot.sz; cfg: slot.entry.data; onDataEdited: d => slot.save(d); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cRem; RemindersWidget { size: slot.sz; cfg: slot.entry.data; onDataEdited: d => slot.save(d); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cPhoto; PhotoWidget { size: slot.sz; cfg: slot.entry.data; onPickRequested: win.pickPhoto(slot.wid); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cStocks; StocksWidget { size: slot.sz; cfg: slot.entry.data; onClicked: win.editSymbols(slot.wid); onContextRequested: (x, y) => slot.ctx(x, y) } }
            Component { id: cAlarms; AlarmsWidget { size: slot.sz; onClicked: ShellState.openClock("alarms"); onContextRequested: (x, y) => slot.ctx(x, y) } }

            // Chế độ sửa: kéo để dời (bắt dính lưới; chỗ đã có widget thì quay về)
            MouseArea {
                anchors.fill: parent
                enabled: win.editing
                visible: enabled
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: slot
                drag.threshold: 4
                onPressed: slot.dragging = true
                onReleased: {
                    const c = Math.round((slot.x - win.x0) / win.pitch), r = Math.round((slot.y - win.y0) / win.pitch);
                    slot.dragging = false;
                    if (win.fits(slot.wid, c, r, slot.entry.size) && (c !== slot.entry.col || r !== slot.entry.row))
                        win.patch(slot.wid, { col: c, row: r });
                    slot.x = Qt.binding(() => win.x0 + slot.entry.col * win.pitch);
                    slot.y = Qt.binding(() => win.y0 + slot.entry.row * win.pitch);
                }
            }
            Rectangle {   // "−" gỡ widget
                visible: win.editing
                x: -8; y: -8
                width: 22; height: 22; radius: 11
                color: Theme.dark ? "#3a3a3c" : "#d1d1d6"
                border.width: 1; border.color: Theme.border
                Rectangle { anchors.centerIn: parent; width: 10; height: 2; radius: 1; color: Theme.text }
                MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: win.removeWidget(slot.wid) }
            }
            Rectangle {   // góc đổi cỡ (chỉ widget có hơn một cỡ)
                id: knob
                visible: win.editing && win.types[slot.entry.type].sizes.length > 1
                x: parent.width - 16; y: parent.height - 16
                width: 22; height: 22; radius: 11
                color: Theme.dark ? "#3a3a3c" : "#d1d1d6"
                border.width: 1; border.color: Theme.border
                Glyph { anchors.centerIn: parent; code: 0xF0A3C; size: 12; color: Theme.text }   // nf-md-resize
                MouseArea {
                    anchors.fill: parent; anchors.margins: -4
                    cursorShape: Qt.SizeFDiagCursor
                    property point start
                    onPressed: m => start = mapToItem(fullArea, m.x, m.y)
                    onReleased: m => {
                        const p = mapToItem(fullArea, m.x, m.y);
                        const w = slot.span[0] * win.pitch + (p.x - start.x), h = slot.span[1] * win.pitch + (p.y - start.y);
                        const want = h > 1.5 * win.pitch ? "l" : w > 1.5 * win.pitch ? "m" : "s";
                        const allowed = win.types[slot.entry.type].sizes;
                        // cỡ cho phép gần nhất với cỡ muốn
                        const order = ["s", "m", "l"], wi = order.indexOf(want);
                        const best = allowed.slice().sort((a, b) => Math.abs(order.indexOf(a) - wi) - Math.abs(order.indexOf(b) - wi))[0];
                        win.resize(slot.wid, best);
                    }
                }
            }
        }
    }

    // ── Thanh "Xong" và bảng thêm widget (chế độ sửa) ──
    Rectangle {
        visible: win.editing
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.barHeight + 12
        width: doneT.implicitWidth + 36; height: 32; radius: 16
        color: Theme.accent
        Text { id: doneT; anchors.centerIn: parent; textFormat: Text.PlainText; text: Tr.t("Done", "Xong"); color: "white"; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold }
        MouseArea { anchors.fill: parent; onClicked: ShellState.widgetEdit = false }
    }
    Rectangle {
        id: gallery
        visible: win.editing
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 110
        width: gRow.implicitWidth + 28; height: gRow.implicitHeight + 46
        radius: 20
        color: Theme.glassStrong
        LiquidGlass { radius: parent.radius }
        border.width: 1; border.color: Theme.border
        MouseArea { anchors.fill: parent }   // không cho bấm xuyên (thoát chế độ sửa)
        Text {
            x: 16; y: 10
            textFormat: Text.PlainText
            text: Tr.t("Add Widgets", "Thêm widget")
            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
        }
        Row {
            id: gRow
            x: 14; y: 32
            spacing: 10
            Repeater {
                model: win.typeOrder
                delegate: Rectangle {
                    required property string modelData
                    width: 84; height: 84; radius: 16
                    color: gMa.containsMouse ? Theme.tileHover : Theme.tile
                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Glyph { anchors.horizontalCenter: parent.horizontalCenter; code: win.types[parent.parent.modelData].glyph; size: 24; color: Theme.text }
                        Text {
                            width: 76; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: Tr.t(win.types[parent.parent.modelData].en, win.types[parent.parent.modelData].vi)
                            color: Theme.text; font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                    Rectangle {
                        x: parent.width - 18; y: -4
                        width: 20; height: 20; radius: 10
                        color: Theme.green
                        Rectangle { anchors.centerIn: parent; width: 10; height: 2; color: "white" }
                        Rectangle { anchors.centerIn: parent; width: 2; height: 10; color: "white" }
                    }
                    MouseArea { id: gMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.addWidget(parent.modelData) }
                }
            }
        }
    }

    // Menu chuột phải của widget (như "Sửa widget…" trên macOS)
    PopupWindow {
        id: menu
        property point at: Qt.point(0, 0)
        property string target: ""
        readonly property var entry: win.entries[target] || null
        readonly property var sizes: entry ? win.types[entry.type].sizes : []
        visible: false
        color: "transparent"
        anchor.window: win
        anchor.rect.x: at.x
        anchor.rect.y: at.y
        anchor.gravity: Edges.Bottom | Edges.Right
        implicitWidth: 220
        implicitHeight: mcol.implicitHeight + 10
        DeferredGrab { want: menu.visible; windows: [menu, win]; onCleared: menu.visible = false }
        // mở Launchpad / Mission Control / Spotlight / Cài đặt thì đóng menu
        Connections {
            target: ShellState
            function onLaunchpadOpenChanged() { menu.visible = false }
            function onMissionControlOpenChanged() { menu.visible = false }
            function onSpotlightOpenChanged() { menu.visible = false }
            function onSettingsOpenChanged() { menu.visible = false }
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            LiquidGlass { radius: parent.radius }
            border.width: 1
            border.color: Theme.border
            Column {
                id: mcol
                y: 5
                width: parent.width
                // đổi cỡ nhanh
                Repeater {
                    model: menu.sizes.length > 1 ? menu.sizes : []
                    MenuItem {
                        required property string modelData
                        width: mcol.width
                        reserveCheck: true
                        checked: menu.entry && menu.entry.size === modelData
                        text: ({ s: Tr.t("Small", "Nhỏ"), m: Tr.t("Medium", "Vừa"), l: Tr.t("Large", "Lớn") })[modelData]
                        onTriggered: { menu.visible = false; win.resize(menu.target, modelData) }
                    }
                }
                MenuItem { visible: menu.sizes.length > 1; separator: true }
                MenuItem {
                    visible: menu.entry !== null && menu.entry.type === "photo"
                    text: Tr.t("Choose Photo…", "Chọn ảnh…")
                    onTriggered: { menu.visible = false; win.pickPhoto(menu.target) }
                }
                MenuItem {
                    visible: menu.entry !== null && menu.entry.type === "stocks"
                    text: Tr.t("Edit Symbols…", "Sửa mã chứng khoán…")
                    onTriggered: { menu.visible = false; win.editSymbols(menu.target) }
                }
                MenuItem { text: Tr.t("Remove Widget", "Gỡ widget"); onTriggered: { menu.visible = false; win.removeWidget(menu.target) } }
                MenuItem { separator: true }
                MenuItem { text: Tr.t("Edit Widgets…", "Sửa widget…"); onTriggered: { menu.visible = false; ShellState.widgetEdit = true } }
                MenuItem { text: Tr.t("Hide Widgets", "Ẩn widget"); onTriggered: { menu.visible = false; Prefs.set("desktopWidgets", "off") } }
            }
        }
    }
}
