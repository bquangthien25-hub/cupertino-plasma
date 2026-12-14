import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// Thông báo lớn khi báo thức / hẹn giờ reo (Clock.ringing): Dừng · Báo lại (9 phút).
PanelWindow {
    id: win
    screen: ShellState.focusedScreen
    visible: Clock.ringing !== ""
    anchors { top: true }
    margins { top: Theme.barHeight + 10 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 360
    implicitHeight: 92
    color: "transparent"
    WlrLayershell.namespace: "quickshell:alarm"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.glassStrong
        LiquidGlass { radius: parent.radius }
        border.width: 1
        border.color: Theme.border
        Glyph {
            id: bell
            x: 18; anchors.verticalCenter: parent.verticalCenter
            code: 0xF0020   // nf-md-alarm
            size: 30
            color: Theme.orange
            SequentialAnimation on rotation {
                running: win.visible; loops: Animation.Infinite
                NumberAnimation { to: 14; duration: 90 } NumberAnimation { to: -14; duration: 180 } NumberAnimation { to: 0; duration: 90 }
                PauseAnimation { duration: 500 }
            }
        }
        Column {
            anchors.left: bell.right; anchors.leftMargin: 14
            anchors.right: btns.left; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: Clock.ringing; color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text {
                textFormat: Text.PlainText
                text: String(Clock.now.getHours()).padStart(2, "0") + ":" + String(Clock.now.getMinutes()).padStart(2, "0")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13
            }
        }
        Column {
            id: btns
            anchors.right: parent.right; anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Btn { text: Tr.t("Stop", "Dừng"); onClicked: Clock.stopRing() }
            Btn { visible: Clock.ringingSnooze; text: Tr.t("Snooze", "Báo lại"); onClicked: Clock.snooze() }
        }
    }
    component Btn: Rectangle {
        id: b
        property string text
        signal clicked()
        width: 84; height: 30; radius: 8
        color: ma.containsMouse ? Theme.tileHover : Theme.tile
        Text { anchors.centerIn: parent; textFormat: Text.PlainText; text: b.text; color: Theme.text; font.family: Theme.font; font.pixelSize: 13 }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
    }
}
