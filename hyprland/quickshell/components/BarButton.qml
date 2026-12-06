import QtQuick
import qs

// Ô bấm trên Menu Bar: nền sáng nhẹ khi hover / đang mở (giống macOS).
Item {
    id: root
    default property alias content: row.data
    property bool active: false
    property int padding: 7
    readonly property bool hovered: ma.containsMouse
    signal clicked(var mouse)
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        radius: 5
        color: root.active ? Theme.fg(0.2) : (ma.containsMouse ? Theme.hover : "transparent")
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => root.clicked(mouse)
    }
}
