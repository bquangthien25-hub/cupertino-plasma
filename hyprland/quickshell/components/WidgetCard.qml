import QtQuick
import qs

// Khung widget kiểu macOS Sonoma: bo 22px, kính mờ. Cỡ "small" 164×164, "medium" 344×164.
Rectangle {
    id: root
    default property alias content: inner.data
    property string size: "small"
    property int pad: 14
    readonly property int unit: 164
    readonly property int gap: 16
    width: size === "medium" ? unit * 2 + gap : unit
    height: unit
    radius: 22
    color: Theme.glass
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.10)
    clip: true
    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.pad
    }
}
