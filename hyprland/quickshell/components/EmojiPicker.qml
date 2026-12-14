import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.services

// Bảng Emoji (Super+.), như Character Viewer của macOS: tìm bằng tiếng Anh hoặc tiếng Việt
// (có dấu hay không dấu đều được), chọn theo nhóm, nhóm "Dùng gần đây" đầu tiên.
//   Enter / bấm: chèn vào app đang dùng  ·  mũi tên: di chuyển  ·  Esc: đóng
// Dữ liệu: assets/emoji.json (tools/gen-emoji.py, từ Unicode + CLDR).
// Chèn: wtype gõ thẳng emoji nếu có; không có thì copy rồi dán (emoji vào lịch sử clipboard).
PanelWindow {
    id: win
    visible: ShellState.emojiOpen
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:emoji"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string emojiFont: "Noto Color Emoji"
    property var groups: []          // [{en, vi, items: [[emoji, tên en, tên vi, từ khoá]]}]
    property var recent: []          // emoji, mới nhất trước
    property int tab: 0              // 0 = gần đây (nếu có), còn lại theo nhóm
    readonly property bool hasRecent: recent.length > 0
    readonly property string q: input.text.trim().toLowerCase()
    readonly property var lookup: {   // emoji → mục, cho nhóm gần đây
        const m = {};
        for (const g of groups) for (const it of g.items) m[it[0]] = it;
        return m;
    }
    readonly property var shown: {
        if (q !== "") {
            const words = q.split(/\s+/), out = [];
            for (const g of groups) for (const it of g.items) {
                if (words.every(w => it[3].includes(w))) { out.push(it); if (out.length >= 240) return out; }
            }
            return out;
        }
        if (hasRecent && tab === 0) return recent.map(e => lookup[e] || [e, "", "", ""]);
        const g = groups[tab - (hasRecent ? 1 : 0)];
        return g ? g.items : [];
    }
    readonly property var current: grid.currentIndex >= 0 && grid.currentIndex < shown.length ? shown[grid.currentIndex] : null

    FileView {
        id: dataFile
        path: Quickshell.shellPath("assets/emoji.json")
        printErrors: false
        onLoaded: { try { win.groups = JSON.parse(text()) } catch (e) { win.groups = [] } }
    }
    readonly property string recentPath: Quickshell.env("HOME") + "/.local/state/cupertino-plasma/emoji-recent.json"
    FileView {
        id: recentFile
        path: win.recentPath
        printErrors: false
        onLoaded: { try { win.recent = JSON.parse(text()).slice(0, 32) } catch (e) { win.recent = [] } }
    }

    onShownChanged: grid.currentIndex = shown.length > 0 ? 0 : -1
    onVisibleChanged: {
        if (visible) {
            input.text = "";
            tab = 0;
            grid.currentIndex = shown.length > 0 ? 0 : -1;
            input.forceActiveFocus();
        }
    }

    function close() { ShellState.emojiOpen = false }
    function insert(e) {
        if (!e) return;
        close();
        recent = [e].concat(recent.filter(x => x !== e)).slice(0, 32);
        Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/cupertino-plasma"]);
        recentFile.setText(JSON.stringify(recent));
        Quickshell.execDetached(["sh", "-c",
            'sleep 0.15; if command -v wtype >/dev/null; then wtype -- "$0"; else printf %s "$0" | wl-copy && sleep 0.1 && hyprctl eval \'cupertino_menu("paste")\'; fi',
            e]);
    }

    MouseArea { anchors.fill: parent; onClicked: win.close() }

    Rectangle {
        id: box
        width: Math.min(440, parent.width - 48)
        height: Math.min(440, parent.height - 80)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
        radius: Theme.radiusPanel
        color: Theme.glass
        LiquidGlass { radius: parent.radius }
        border.width: 1
        border.color: Theme.border
        clip: true
        scale: win.visible ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }

        // ── Ô tìm kiếm ──
        Rectangle {
            id: search
            x: 12; y: 12
            width: parent.width - 24
            height: 32
            radius: 8
            color: Theme.tile
            Glyph { id: mag; x: 10; anchors.verticalCenter: parent.verticalCenter; code: 0xF002; size: 13; color: Theme.textDim }
            TextInput {
                id: input
                anchors.left: mag.right; anchors.leftMargin: 8
                anchors.right: parent.right; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.font
                font.pixelSize: 14
                clip: true
                Text {
                    textFormat: Text.PlainText
                    visible: input.text === ""
                    text: Tr.t("Search", "Tìm kiếm")
                    color: Theme.textFaint
                    font: input.font
                }
                Keys.onEscapePressed: win.close()
                Keys.onReturnPressed: win.insert(win.current ? win.current[0] : "")
                Keys.onEnterPressed: win.insert(win.current ? win.current[0] : "")
                Keys.onLeftPressed: grid.moveCurrentIndexLeft()
                Keys.onRightPressed: grid.moveCurrentIndexRight()
                Keys.onUpPressed: grid.moveCurrentIndexUp()
                Keys.onDownPressed: grid.moveCurrentIndexDown()
                Keys.onTabPressed: { if (win.q === "") win.tab = (win.tab + 1) % tabs.count }
                Keys.onBacktabPressed: { if (win.q === "") win.tab = (win.tab - 1 + tabs.count) % tabs.count }
            }
        }

        // ── Nhóm ──
        Row {
            id: tabRow
            anchors.top: search.bottom; anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            visible: win.q === ""
            Repeater {
                id: tabs
                model: (win.hasRecent ? ["🕘"] : []).concat(["😀", "👋", "🐻", "🍔", "✈️", "⚽", "💡", "❤️", "🏁"].slice(0, win.groups.length))
                delegate: Rectangle {
                    id: tb
                    required property string modelData
                    required property int index
                    width: 38; height: 30; radius: 7
                    color: win.tab === index ? Theme.hover : tbMa.containsMouse ? Theme.tile : "transparent"
                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: tb.modelData
                        font.family: win.emojiFont
                        font.pixelSize: 17
                        opacity: win.tab === tb.index ? 1 : 0.55
                    }
                    MouseArea { id: tbMa; anchors.fill: parent; hoverEnabled: true; onClicked: { win.tab = tb.index; input.forceActiveFocus() } }
                }
            }
        }
        Text {
            id: title
            textFormat: Text.PlainText
            anchors.top: win.q === "" ? tabRow.bottom : search.bottom; anchors.topMargin: 8
            x: 16
            text: win.q !== "" ? Tr.t("Search Results", "Kết quả tìm kiếm")
                : win.hasRecent && win.tab === 0 ? Tr.t("Frequently Used", "Dùng gần đây")
                : (g => g ? Tr.t(g.en, g.vi) : "")(win.groups[win.tab - (win.hasRecent ? 1 : 0)])
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
        }

        // ── Lưới emoji ──
        GridView {
            id: grid
            anchors { top: title.bottom; topMargin: 4; bottom: foot.top; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 42)))
            cellHeight: 42
            clip: true
            model: win.shown
            currentIndex: -1
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: cell
                required property var modelData
                required property int index
                width: grid.cellWidth; height: grid.cellHeight
                radius: 8
                color: GridView.isCurrentItem ? Theme.accent : cellMa.containsMouse ? Theme.hover : "transparent"
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: cell.modelData[0]
                    font.family: win.emojiFont
                    font.pixelSize: 24
                }
                MouseArea {
                    id: cellMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: grid.currentIndex = cell.index
                    onClicked: win.insert(cell.modelData[0])
                }
            }
        }
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: grid
            visible: win.shown.length === 0 && win.groups.length > 0
            text: Tr.t("No Emoji Found", "Không tìm thấy emoji")
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 13
        }

        // ── Tên emoji đang chọn ──
        Rectangle { anchors.bottom: foot.top; width: parent.width; height: 1; color: Theme.separator }
        Item {
            id: foot
            anchors.bottom: parent.bottom
            width: parent.width
            height: 34
            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left; anchors.leftMargin: 16
                anchors.right: parent.right; anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: win.current ? (Tr.t(win.current[1], win.current[2] || win.current[1]) || win.current[0]) : ""
                color: Theme.text
                font.family: Theme.font; font.pixelSize: 12
            }
        }
    }
}
