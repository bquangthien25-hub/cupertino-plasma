import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// Hộp thoại sau khi đổi độ phân giải / tần số quét: "Giữ thay đổi" hoặc "Hoàn tác", tự hoàn tác sau 15 giây.
PanelWindow {
    id: win
    screen: ShellState.focusedScreen
    visible: DisplayChange.pending || DisplayChange.failed !== ""
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:display-confirm"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: DisplayChange.pending ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { item: card }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 380
        height: col.implicitHeight + 40
        radius: 16
        color: Theme.glassStrong
        LiquidGlass { radius: parent.radius }
        border.width: 1
        border.color: Theme.border
        focus: true
        Keys.onReturnPressed: DisplayChange.keep()
        Keys.onEnterPressed: DisplayChange.keep()
        Keys.onEscapePressed: DisplayChange.revert()

        Column {
            id: col
            x: 22; y: 20
            width: parent.width - 44
            spacing: 8
            Glyph {
                anchors.horizontalCenter: parent.horizontalCenter
                code: DisplayChange.failed ? 0xF0026 : 0xF0379   // cảnh báo / màn hình
                size: 38
                color: DisplayChange.failed ? Theme.orange : Theme.accent
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: DisplayChange.failed ? DisplayChange.failed
                                           : Tr.t("Keep these display settings?", "Giữ thiết lập màn hình này?")
                color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: DisplayChange.failed
                      ? Tr.t("The previous settings were restored.", "Đã trả về thiết lập trước đó.")
                      : Tr.t("Reverting to the previous settings in ", "Tự trả về thiết lập cũ sau ") + DisplayChange.remaining
                        + Tr.t(" seconds.", " giây.")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
            }
            Item { width: 1; height: 6 }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Btn { visible: DisplayChange.pending; text: Tr.t("Revert", "Hoàn tác"); onClicked: DisplayChange.revert() }
                Btn { visible: DisplayChange.pending; primary: true; text: Tr.t("Keep Changes", "Giữ thay đổi"); onClicked: DisplayChange.keep() }
                Btn { visible: !DisplayChange.pending; primary: true; text: "OK"; onClicked: DisplayChange.failed = "" }
            }
        }
    }
    component Btn: Rectangle {
        id: b
        property string text
        property bool primary: false
        signal clicked()
        width: 150; height: 32; radius: 8
        color: b.primary ? (ma.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
                         : (ma.containsMouse ? Theme.tileHover : Theme.tile)
        Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: b.text
            color: b.primary ? "white" : Theme.text
            font.family: Theme.font; font.pixelSize: 13; font.weight: b.primary ? Font.DemiBold : Font.Normal
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }
}
