import QtQuick
import qs

// Nút bấm nhỏ kiểu macOS (xám, hoặc xanh khi primary).
Rectangle {
    id: root
    property string text: ""
    property bool primary: false
    signal clicked()
    implicitWidth: label.implicitWidth + 22
    implicitHeight: 24
    radius: 6
    opacity: enabled ? 1 : 0.45
    color: primary ? (ma.pressed ? Qt.darker(Theme.accent, 1.2) : Theme.accent)
                   : (ma.pressed ? Theme.fg(0.22) : ma.containsMouse ? Theme.fg(0.17) : Theme.fg(0.12))
    Text {
        textFormat: Text.PlainText
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Theme.text
        font.family: Theme.font; font.pixelSize: 12
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: root.enabled; onClicked: root.clicked() }
}
