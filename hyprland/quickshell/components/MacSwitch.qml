import QtQuick
import qs

// Công tắc kiểu macOS (dùng chung: menu Menu Bar, System Settings): rãnh bo tròn, xanh khi bật, núm trắng trượt.
Item {
    id: root
    property bool checked: false
    signal toggled(bool value)
    implicitWidth: 38; implicitHeight: 22
    opacity: enabled ? 1 : 0.4
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.fg(0.16)
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Rectangle {
            width: parent.height - 4; height: width; radius: width / 2
            y: 2
            x: root.checked ? parent.width - width - 2 : 2
            color: "white"
            Behavior on x { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        }
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
