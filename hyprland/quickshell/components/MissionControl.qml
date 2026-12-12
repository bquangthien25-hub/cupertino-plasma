import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.services

// Mission Control (vuốt 3 ngón lên / Ctrl+↑): dải Spaces phía trên + lưới cửa sổ của Space hiện tại
// (ảnh chụp trực tiếp qua ScreencopyView). Bấm cửa sổ để chuyển tới, Esc để thoát.
PanelWindow {
    id: win
    visible: ShellState.missionControlOpen
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.35)
    WlrLayershell.namespace: "quickshell:missioncontrol"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var hmon: screen ? Hyprland.monitorFor(screen) : null
    readonly property int wsId: hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : -1
    readonly property var wins: Apps.clients.filter(c => c.workspace && c.workspace.id === wsId && c.mapped !== false)
    // Cửa sổ đã thu nhỏ xuống Dock (special:minimized) — hiện thành hàng riêng ở cuối, như App Exposé
    readonly property var minWins: Apps.clients.filter(c => Apps.isMinimized(c) && c.mapped !== false)
    readonly property var spaces: Hyprland.workspaces.values.filter(w => w.id > 0).sort((a, b) => a.id - b.id)

    onVisibleChanged: if (visible) { Apps.refresh(); keyCatcher.forceActiveFocus(); }

    function close() { ShellState.missionControlOpen = false }
    // Xoá Desktop: dồn cửa sổ sang Desktop bên trái (Desktop đầu tiên thì sang bên phải) — windowfx.lua
    function removeSpace(id) {
        const ids = spaces.map(w => w.id);
        const i = ids.indexOf(id);
        if (i < 0 || ids.length < 2) return;
        const target = i > 0 ? ids[i - 1] : ids[i + 1];
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_space_remove(${id}, ${target})`]);
    }
    function toplevelFor(addr) {
        const a = (addr || "").replace(/^0x/, "");
        return Hyprland.toplevels.values.find(t => (t.address || "").replace(/^0x/, "") === a) || null;
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()
        Keys.onPressed: event => {
            if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                Apps.dispatch(`hl.dsp.focus({ workspace = ${event.key - Qt.Key_0}, on_current_monitor = true })`);
            }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: win.close() }

    // ── Spaces ──
    Row {
        id: spacesRow
        anchors.horizontalCenter: parent.horizontalCenter
        y: 18
        spacing: 14
        Repeater {
            model: win.spaces
            delegate: Column {
                required property var modelData
                spacing: 5
                Rectangle {
                    width: 168; height: 94; radius: 10
                    color: Theme.fg(0.08)
                    border.width: modelData.id === win.wsId ? 2 : 1
                    border.color: modelData.id === win.wsId ? Theme.accent : Theme.border
                    // icon các app trong Space
                    Flow {
                        anchors.centerIn: parent
                        width: parent.width - 20
                        spacing: 4
                        Repeater {
                            model: Apps.clients.filter(c => c.workspace && c.workspace.id === modelData.id).slice(0, 8)
                            delegate: IconImage {
                                required property var modelData
                                width: 26; height: 26
                                source: Apps.iconFor(modelData.class)
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Apps.dispatch(`hl.dsp.focus({ workspace = ${modelData.id}, on_current_monitor = true })`)
                    }
                    // ✕ xoá Desktop (rê chuột vào mới hiện; không có khi chỉ còn một Desktop)
                    HoverHandler { id: spaceHover }
                    Rectangle {
                        visible: spaceHover.hovered && win.spaces.length > 1
                        x: -7; y: -7
                        width: 22; height: 22; radius: 11
                        color: closeArea.containsMouse ? "#5a5a5e" : "#3a3a3c"
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                        Glyph { anchors.centerIn: parent; code: 0xF00D; size: 11; color: "white" }
                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: win.removeSpace(modelData.id)
                        }
                    }
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Desktop " + modelData.id
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
        }
        // + Space mới
        Rectangle {
            width: 60; height: 94; radius: 10
            color: Theme.fg(0.06)
            border.width: 1; border.color: Theme.border
            Glyph { anchors.centerIn: parent; code: 0xF067; size: 20; color: Theme.textDim }
            MouseArea {
                anchors.fill: parent
                onClicked: Apps.dispatch(`hl.dsp.focus({ workspace = "emptynm" })`)
            }
        }
    }

    // ── Lưới cửa sổ ──
    Item {
        id: area
        anchors.fill: parent
        anchors.topMargin: 150
        anchors.bottomMargin: win.minWins.length > 0 ? 200 : 60
        anchors.leftMargin: 60
        anchors.rightMargin: 60

        readonly property int n: win.wins.length
        readonly property int cols: Math.max(1, Math.min(n, Math.ceil(Math.sqrt(n * width / Math.max(1, height) * 0.75))))
        readonly property int rows: Math.max(1, Math.ceil(n / cols))
        readonly property real cellW: width / cols
        readonly property real cellH: height / rows

        Text {
            textFormat: Text.PlainText
            visible: area.n === 0
            anchors.centerIn: parent
            text: Tr.t("No windows on this Desktop", "Không có cửa sổ nào trên Desktop này")
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 16
        }

        Repeater {
            model: win.wins
            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property var tl: win.toplevelFor(modelData.address)
                readonly property real ar: modelData.size[0] / Math.max(1, modelData.size[1])
                readonly property real maxW: area.cellW - 36
                readonly property real maxH: area.cellH - 44
                width: Math.min(maxW, maxH * ar)
                height: width / ar
                x: (index % area.cols) * area.cellW + (area.cellW - width) / 2
                y: Math.floor(index / area.cols) * area.cellH + (area.cellH - 28 - height) / 2

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -3
                    radius: 12
                    color: "transparent"
                    border.width: 3
                    border.color: Theme.accent
                    visible: cm.containsMouse
                }
                ClippingRectangle {
                    anchors.fill: parent
                    radius: 10
                    color: Theme.fg(0.08)
                    border.width: 1
                    border.color: Theme.border
                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: card.tl && win.visible ? card.tl.wayland : null
                        live: false
                    }
                    IconImage {
                        visible: !card.tl
                        anchors.centerIn: parent
                        width: 64; height: 64
                        source: Apps.iconFor(card.modelData.class)
                    }
                }
                IconImage {
                    width: 34; height: 34
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.bottom
                    source: Apps.iconFor(card.modelData.class)
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.top: parent.bottom
                    anchors.topMargin: 20
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, parent.width)
                    visible: cm.containsMouse
                    text: card.modelData.title
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 12
                }
                MouseArea {
                    id: cm
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) {
                            Apps.dispatch(`hl.dsp.window.close({ window = "address:${card.modelData.address}" })`);
                            return;
                        }
                        win.close();                                  // đóng lớp phủ trước, rồi mới focus
                        Apps.focusAddress(card.modelData.address);
                    }
                }
            }
        }
    }

    // ── Đã thu nhỏ ──
    Column {
        visible: win.minWins.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        spacing: 8
        Rectangle {   // vạch ngăn cách với lưới cửa sổ
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(minRow.width, 240); height: 1
            color: Theme.border
        }
        Text {
            textFormat: Text.PlainText
            anchors.horizontalCenter: parent.horizontalCenter
            text: Tr.t("Minimized", "Đã thu nhỏ")
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
        }
        Row {
            id: minRow
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18
            Repeater {
                model: win.minWins.slice(0, Math.max(1, Math.floor((win.width - 120) / 178)))
                delegate: Item {
                    id: mcard
                    required property var modelData
                    readonly property var tl: win.toplevelFor(modelData.address)
                    readonly property real ar: modelData.size[0] / Math.max(1, modelData.size[1])
                    width: 160; height: 126
                    Rectangle {
                        anchors.fill: thumb
                        anchors.margins: -3
                        radius: 10
                        color: "transparent"
                        border.width: 3
                        border.color: Theme.accent
                        visible: mm.containsMouse
                    }
                    ClippingRectangle {
                        id: thumb
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(160, 90 * mcard.ar); height: width / mcard.ar
                        radius: 8
                        color: Theme.fg(0.08)
                        border.width: 1
                        border.color: Theme.border
                        ScreencopyView {
                            id: mshot
                            anchors.fill: parent
                            captureSource: mcard.tl && win.visible ? mcard.tl.wayland : null
                            live: false
                        }
                        // không chụp được (cửa sổ ẩn không có hình) → icon app lớn
                        IconImage {
                            visible: !mshot.hasContent
                            anchors.centerIn: parent
                            width: 48; height: 48
                            source: Apps.iconFor(mcard.modelData.class)
                        }
                    }
                    IconImage {
                        width: 28; height: 28
                        anchors.horizontalCenter: thumb.horizontalCenter
                        anchors.verticalCenter: thumb.bottom
                        source: Apps.iconFor(mcard.modelData.class)
                    }
                    Text {
                        textFormat: Text.PlainText
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, parent.width)
                        text: Apps.nameFor(mcard.modelData.class)
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 11
                    }
                    MouseArea {
                        id: mm
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton) {
                                Apps.dispatch(`hl.dsp.window.close({ window = "address:${mcard.modelData.address}" })`);
                                return;
                            }
                            win.close();
                            Apps.restore(mcard.modelData);         // nở ra từ Dock về Space hiện tại
                        }
                    }
                }
            }
        }
    }
}
