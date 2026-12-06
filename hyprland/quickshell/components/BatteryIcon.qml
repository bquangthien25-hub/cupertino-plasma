import QtQuick
import qs

// Pin vẽ tay kiểu macOS: khung bo góc + mức pin + núm bên phải + tia sét khi sạc.
Item {
    id: root
    property real level: 1.0      // 0..1
    property bool charging: false
    property bool limited: false  // Conservation mode (giới hạn 80%)
    implicitWidth: 27
    implicitHeight: 13

    Rectangle {
        id: body
        width: 24; height: 12
        anchors.verticalCenter: parent.verticalCenter
        radius: 3.5
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.5)
        Rectangle {
            x: 2; y: 2
            height: parent.height - 4
            width: Math.max(1.5, (parent.width - 4) * Math.min(1, Math.max(0, root.level)))
            radius: 1.5
            color: root.charging ? Theme.green : (root.level <= 0.2 ? Theme.red : Theme.text)
        }
    }
    Rectangle {
        anchors.left: body.right
        anchors.leftMargin: 1
        anchors.verticalCenter: body.verticalCenter
        width: 1.5; height: 4
        radius: 1
        color: Qt.rgba(1, 1, 1, 0.5)
    }
    Glyph {
        visible: root.charging
        anchors.centerIn: body
        code: 0xF0E7          // bolt
        size: 10
        color: "white"
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.6)
    }
}
