import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Io
import qs
import qs.services
import "convert.js" as Convert

// Spotlight (Cmd+Space): ô tìm kiếm kính mờ giữa màn hình.
//   tên app  → mở app        |  2*(3+4)  → máy tính nhanh (Enter = copy kết quả)
//   > lệnh   → chạy lệnh shell (Enter: chạy nền, Shift+Enter: chạy trong Terminal và giữ cửa sổ)
//   5 km to mi · 100 usd · 37 c → đổi đơn vị / tiền tệ (convert.js; tỷ giá cache 12 giờ)
//   tên / nội dung tệp → mục "Tài liệu" (LocalSearch, scripts/spotlight-search.py).
//     Enter: mở tệp · Shift+Enter: hiện trong Finder
PanelWindow {
    id: win
    visible: ShellState.spotlightOpen
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:spotlight"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property int selected: 0
    readonly property string q: input.text
    readonly property bool isCmd: q.startsWith(">")
    readonly property string mathResult: {
        const s = q.trim();
        if (isCmd || !/^[0-9+\-*/%^().,\s]+$/.test(s) || !/[0-9]/.test(s) || !/[+\-*/%^]/.test(s.replace(/^-/, ""))) return "";
        try {
            const v = Function('"use strict"; return (' + s.replace(/,/g, ".").replace(/\^/g, "**") + ")")();
            if (typeof v !== "number" || !isFinite(v)) return "";
            return String(Math.round(v * 1e10) / 1e10);
        } catch (e) { return ""; }
    }
    // Đổi đơn vị / tiền tệ
    property var rates: null
    readonly property var conv: isCmd || mathResult !== "" ? null : Convert.convert(q, rates)
    readonly property bool hasConv: conv !== null && conv.pending !== true
    FileView {
        path: Quickshell.env("HOME") + "/.cache/cupertino-plasma/rates.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { win.rates = JSON.parse(text()).rates } catch (e) {} }
    }
    Process { id: ratesProc; command: [SysInfo.scripts + "/spotlight-search.py", "rates"] }

    readonly property var apps: isCmd || mathResult !== "" || hasConv ? [] : AppSearch.query(q, 5)
    // Tài liệu: tìm sau khi ngừng gõ 180 ms
    property var files: []
    property string filesFor: ""
    Timer {
        id: fileDelay
        interval: 180
        onTriggered: {
            const t = win.q.trim();
            if (t.length < 2 || win.isCmd || win.mathResult !== "" || win.hasConv) { win.files = []; return; }
            if (fileProc.running) { fileDelay.restart(); return; }
            fileProc.query = t;
            fileProc.command = [SysInfo.scripts + "/spotlight-search.py", "files", t];
            fileProc.running = true;
        }
    }
    onQChanged: { if (q.trim().length < 2) files = []; fileDelay.restart() }
    Process {
        id: fileProc
        property string query: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (fileProc.query !== win.q.trim()) return;   // đã gõ tiếp
                try { win.files = JSON.parse(text) } catch (e) { win.files = [] }
            }
        }
    }
    function fileIcon(f) {
        if (f.mime === "inode/directory") return "folder";
        if (f.mime === "") return "text-x-generic";
        return f.mime.replace("/", "-");
    }
    // Một danh sách để di chuyển bằng phím: app trước, tài liệu sau
    readonly property var results: apps.map(e => ({ kind: "app", e: e })).concat(files.map(f => ({ kind: "file", f: f })))

    onVisibleChanged: {
        if (visible) { ratesProc.running = true; input.text = ShellState.spotlightPrefill; ShellState.spotlightPrefill = ""; selected = 0; input.forceActiveFocus(); }
    }
    onAppsChanged: selected = 0   // tài liệu đến sau không làm mất chỗ đang chọn
    onTopNameChanged: ShellState.spotlightTop = topName
    readonly property string topName: isCmd ? "> " + q.slice(1).trim()
        : mathResult !== "" ? "= " + mathResult
        : hasConv ? conv.text
        : results.length > 0 ? (r => r.kind === "app" ? r.e.name : r.f.name)(results[Math.min(selected, results.length - 1)]) : ""
    Connections {
        target: ShellState
        function onSpotlightAcceptRequested() { if (win.visible) win.accept(false) }
    }

    function close() { ShellState.spotlightOpen = false }
    function accept(shift) {
        if (isCmd) {
            const cmd = q.slice(1).trim();
            if (cmd !== "") Quickshell.execDetached(shift ? ["ptyxis", "--new-window", "-x", "sh", "-c", cmd + '; exec "${SHELL:-bash}"'] : ["sh", "-c", cmd]);
        } else if (mathResult !== "") {
            Quickshell.execDetached(["wl-copy", mathResult]);
        } else if (hasConv) {
            Quickshell.execDetached(["wl-copy", conv.result]);
        } else if (results.length > 0) {
            const r = results[Math.min(selected, results.length - 1)];
            if (r.kind === "app") Apps.open(r.e);
            else if (shift) Apps.showInFinder(r.f.path);   // hiện trong Finder
            else Apps.openPath(r.f.path);
        }
        close();
    }

    // bấm ra ngoài để đóng
    MouseArea { anchors.fill: parent; onClicked: win.close() }

    Rectangle {
        id: box
        width: Math.min(680, parent.width - 48)   // màn nhỏ / scale lớn: không tràn mép
        height: column.implicitHeight
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.22
        radius: Theme.radiusPanel
        color: Theme.glass
        LiquidGlass { radius: parent.radius }
        border.width: 1
        border.color: Theme.border
        clip: true
        scale: win.visible ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }   // chặn click xuyên xuống nền

        Column {
            id: column
            width: parent.width

            Item {
                width: parent.width
                height: 56
                Glyph {
                    id: glass
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    code: win.isCmd ? 0xF120 : 0xF002
                    size: 20
                    color: Theme.textDim
                }
                TextInput {
                    id: input
                    anchors.left: glass.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.font
                    font.pixelSize: 22
                    font.weight: Font.Light
                    clip: true
                    Text {
                        textFormat: Text.PlainText
                        visible: input.text === ""
                        text: "Spotlight Search"
                        color: Theme.textFaint
                        font: input.font
                    }
                    Keys.onEscapePressed: win.close()
                    Keys.onReturnPressed: event => win.accept(event.modifiers & Qt.ShiftModifier)
                    Keys.onEnterPressed: event => win.accept(event.modifiers & Qt.ShiftModifier)
                    Keys.onDownPressed: win.selected = Math.min(win.selected + 1, Math.max(0, win.results.length - 1))
                    Keys.onUpPressed: win.selected = Math.max(win.selected - 1, 0)
                    Keys.onTabPressed: win.selected = (win.selected + 1) % Math.max(1, win.results.length)
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.separator; visible: extra.height > 0 }

            Item {
                id: extra
                width: parent.width
                height: win.mathResult !== "" || win.isCmd || win.hasConv ? 64 : list.height > 0 ? list.height + 12 : 0

                // Máy tính
                Row {
                    visible: win.mathResult !== ""
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Rectangle {
                        width: 36; height: 36; radius: 9; color: Theme.orange
                        anchors.verticalCenter: parent.verticalCenter
                        Glyph { anchors.centerIn: parent; code: 0xF1EC; size: 18; color: "white" }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { textFormat: Text.PlainText; text: "= " + win.mathResult; color: Theme.text; font.family: Theme.font; font.pixelSize: 22 }
                        Text { textFormat: Text.PlainText; text: Tr.t("Press Enter to copy the result", "Enter để copy kết quả"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                    }
                }
                // Đổi đơn vị / tiền tệ
                Row {
                    visible: win.hasConv
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Rectangle {
                        width: 36; height: 36; radius: 9; color: win.hasConv && win.conv.currency ? Theme.green : Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                        Glyph { anchors.centerIn: parent; code: win.hasConv && win.conv.currency ? 0xF01C1 : 0xF04E1; size: 18; color: "white" }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { textFormat: Text.PlainText; text: win.hasConv ? win.conv.text : ""; color: Theme.text; font.family: Theme.font; font.pixelSize: 22 }
                        Text { textFormat: Text.PlainText; text: Tr.t("Press Enter to copy the result", "Enter để copy kết quả")
                                                                + (win.hasConv && win.conv.currency ? Tr.t(" · approximate rate", " · tỷ giá tham khảo") : "")
                               color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                    }
                }
                // Lệnh shell
                Row {
                    visible: win.isCmd
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Rectangle {
                        width: 36; height: 36; radius: 9; color: Theme.controlBg
                        anchors.verticalCenter: parent.verticalCenter
                        Glyph { anchors.centerIn: parent; code: 0xF489; size: 18; color: Theme.green }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { textFormat: Text.PlainText; text: win.q.slice(1).trim() || Tr.t("Type a command…", "Nhập lệnh…"); color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 16 }
                        Text { textFormat: Text.PlainText; text: Tr.t("Enter: run in background  ·  Shift+Enter: run in Terminal", "Enter: chạy nền  ·  Shift+Enter: chạy trong Terminal"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                    }
                }
                // Ứng dụng + Tài liệu
                Column {
                    id: list
                    y: 6
                    width: parent.width
                    visible: !win.isCmd && win.mathResult === "" && !win.hasConv
                    Repeater {
                        model: win.results
                        delegate: Column {
                            id: rowItem
                            required property var modelData
                            required property int index
                            readonly property bool isApp: modelData.kind === "app"
                            readonly property bool header: index === 0 || win.results[index - 1].kind !== modelData.kind
                            width: list.width
                            Text {
                                textFormat: Text.PlainText
                                visible: rowItem.header
                                x: 18
                                height: 24
                                text: rowItem.isApp ? Tr.t("Applications", "Ứng dụng") : Tr.t("Documents", "Tài liệu")
                                color: Theme.textDim
                                font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                                verticalAlignment: Text.AlignVCenter
                            }
                            Rectangle {
                                x: 8
                                width: list.width - 16
                                height: rowItem.isApp ? 42 : 46
                                radius: 8
                                color: rowItem.index === win.selected ? Theme.accent : "transparent"
                                readonly property bool sel: rowItem.index === win.selected
                                IconImage {
                                    id: ic
                                    x: 10
                                    width: 30; height: 30
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: rowItem.isApp ? Quickshell.iconPath(rowItem.modelData.e.icon, "application-x-executable")
                                                          : Quickshell.iconPath(win.fileIcon(rowItem.modelData.f), "text-x-generic")
                                    asynchronous: true
                                }
                                Column {
                                    anchors.left: ic.right; anchors.leftMargin: 12
                                    anchors.right: side.left; anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        textFormat: Text.PlainText
                                        width: parent.width; elide: Text.ElideMiddle
                                        text: rowItem.isApp ? rowItem.modelData.e.name : rowItem.modelData.f.name
                                        color: Theme.text
                                        font.family: Theme.font; font.pixelSize: 14
                                    }
                                    Text {   // tài liệu: đoạn trích nội dung, hoặc thư mục chứa
                                        textFormat: Text.PlainText
                                        visible: !rowItem.isApp
                                        width: parent.width; elide: Text.ElideRight
                                        text: rowItem.isApp ? "" : (rowItem.modelData.f.snippet || rowItem.modelData.f.dir)
                                        color: parent.parent.sel ? Qt.rgba(1, 1, 1, 0.75) : Theme.textDim
                                        font.family: Theme.font; font.pixelSize: 11
                                    }
                                }
                                Text {
                                    id: side
                                    textFormat: Text.PlainText
                                    anchors.right: parent.right; anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, 200); elide: Text.ElideLeft
                                    text: rowItem.isApp ? (rowItem.modelData.e.genericName || "")
                                                        : (rowItem.modelData.f.snippet ? rowItem.modelData.f.dir : "")
                                    color: parent.sel ? Qt.rgba(1, 1, 1, 0.75) : Theme.textFaint
                                    font.family: Theme.font; font.pixelSize: 12
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: win.selected = rowItem.index
                                    onClicked: mouse => { win.selected = rowItem.index; win.accept(mouse.modifiers & Qt.ShiftModifier) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
