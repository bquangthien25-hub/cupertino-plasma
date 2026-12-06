import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services

// Spotlight (Cmd+Space): ô tìm kiếm kính mờ giữa màn hình.
//   tên app  → mở app        |  2*(3+4)  → máy tính nhanh (Enter = copy kết quả)
//   > lệnh   → chạy lệnh shell (Enter: chạy nền, Shift+Enter: chạy trong kitty và giữ cửa sổ)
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
    readonly property var results: isCmd || mathResult !== "" ? [] : AppSearch.query(q, 8)

    onVisibleChanged: {
        if (visible) { input.text = ShellState.spotlightPrefill; ShellState.spotlightPrefill = ""; selected = 0; input.forceActiveFocus(); }
    }
    onResultsChanged: selected = 0
    onTopNameChanged: ShellState.spotlightTop = topName
    readonly property string topName: isCmd ? "> " + q.slice(1).trim()
        : mathResult !== "" ? "= " + mathResult
        : results.length > 0 ? results[Math.min(selected, results.length - 1)].name : ""
    Connections {
        target: ShellState
        function onSpotlightAcceptRequested() { if (win.visible) win.accept(false) }
    }

    function close() { ShellState.spotlightOpen = false }
    function accept(shift) {
        if (isCmd) {
            const cmd = q.slice(1).trim();
            if (cmd !== "") Quickshell.execDetached(shift ? ["kitty", "--hold", "sh", "-c", cmd] : ["sh", "-c", cmd]);
        } else if (mathResult !== "") {
            Quickshell.execDetached(["wl-copy", mathResult]);
        } else if (results.length > 0) {
            results[Math.min(selected, results.length - 1)].execute();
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
                height: win.mathResult !== "" || win.isCmd ? 64 : list.height > 0 ? list.height + 12 : 0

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
                // Ứng dụng
                Column {
                    id: list
                    y: 6
                    width: parent.width
                    visible: !win.isCmd && win.mathResult === ""
                    Text {
                        textFormat: Text.PlainText
                        visible: win.results.length > 0
                        x: 18
                        height: 22
                        text: Tr.t("Applications", "Ứng dụng")
                        color: Theme.textDim
                        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                        verticalAlignment: Text.AlignVCenter
                    }
                    Repeater {
                        model: win.results
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            x: 8
                            width: list.width - 16
                            height: 42
                            radius: 8
                            color: index === win.selected ? Theme.accent : "transparent"
                            IconImage {
                                id: ic
                                x: 10
                                width: 30; height: 30
                                anchors.verticalCenter: parent.verticalCenter
                                source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                                asynchronous: true
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.left: ic.right; anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 14
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.right: parent.right; anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.genericName || ""
                                color: index === win.selected ? Qt.rgba(1, 1, 1, 0.75) : Theme.textFaint
                                font.family: Theme.font; font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: win.selected = index
                                onClicked: { win.selected = index; win.accept(false) }
                            }
                        }
                    }
                }
            }
        }
    }
}
