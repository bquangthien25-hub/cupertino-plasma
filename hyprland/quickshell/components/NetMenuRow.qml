import QtQuick
import qs

// Dòng mạng / thiết bị trong menu Wi-Fi, Bluetooth (kiểu macOS Sonoma): icon trong vòng
// tròn (xanh khi đang kết nối), tên, chữ nhỏ bên phải. Highlight khi rê chuột.
Item {
    id: root
    property int code: 0
    property string text: ""
    property string detail: ""          // bên phải (vd "82%")
    property bool active: false
    property bool busy: false
    signal clicked()
    width: parent ? parent.width : 260
    height: 32
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 5; anchors.rightMargin: 5
        radius: 5
        color: ma.containsMouse ? Theme.hover : "transparent"
    }
    Rectangle {
        id: dot
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24; radius: 12
        color: root.active ? Theme.accent : Theme.fg(0.14)
        Glyph { anchors.centerIn: parent; code: root.code; size: 13; color: root.active ? "white" : Theme.text }
        // vòng quay khi đang kết nối
        RotationAnimator on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
        border.width: root.busy ? 2 : 0
        border.color: Theme.fg(0.6)
    }
    Text {
        textFormat: Text.PlainText
        anchors.left: dot.right; anchors.leftMargin: 9
        anchors.right: det.left; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    Text {
        textFormat: Text.PlainText
        id: det
        anchors.right: parent.right; anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: root.detail
        color: Theme.textDim
        font.family: Theme.font; font.pixelSize: 11
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
