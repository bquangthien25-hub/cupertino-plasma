import QtQuick
import qs

// Thẻ kính mờ bo 14px trong Control Center.
Rectangle {
    id: root
    default property alias content: inner.data
    property int pad: 10
    radius: Theme.radiusTile
    color: Theme.tile
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.07)
    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.pad
    }
}
