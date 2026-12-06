import QtQuick
import qs

// Một dòng trong menu thả xuống (Apple menu…). Highlight xanh khi hover như macOS.
Item {
    id: root
    property string text: ""
    property string shortcut: ""
    property bool separator: false
    signal triggered()
    width: parent ? parent.width : 220
    height: separator ? 11 : 24

    Rectangle {
        visible: root.separator
        anchors.centerIn: parent
        width: parent.width - 20
        height: 1
        color: Theme.separator
    }
    Rectangle {
        visible: !root.separator
        anchors.fill: parent
        anchors.leftMargin: 5
        anchors.rightMargin: 5
        radius: 5
        color: ma.containsMouse ? Theme.accent : "transparent"
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.shortcut
            color: ma.containsMouse ? Theme.text : Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: !root.separator
        hoverEnabled: true
        onClicked: root.triggered()
    }
}
