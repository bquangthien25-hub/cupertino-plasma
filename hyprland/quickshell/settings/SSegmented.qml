import QtQuick
import qs

// Thanh chọn kiểu macOS (segmented control). options: [{ value, label }]
Rectangle {
    id: root
    property var options: []
    property var value
    signal picked(var value)
    implicitHeight: 24
    implicitWidth: row.implicitWidth + 4
    radius: 7
    color: Theme.fg(0.08)
    Row {
        id: row
        x: 2; y: 2
        Repeater {
            model: root.options
            Rectangle {
                required property var modelData
                readonly property bool sel: modelData.value === root.value
                width: Math.max(56, t.implicitWidth + 20); height: root.height - 4
                radius: 5
                color: sel ? (Theme.dark ? Theme.fg(0.22) : "white") : "transparent"
                Text {
                    textFormat: Text.PlainText
                    id: t
                    anchors.centerIn: parent
                    text: modelData.label
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 12
                    font.weight: parent.sel ? Font.DemiBold : Font.Normal
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(modelData.value) }
            }
        }
    }
}
