import QtQuick
import qs

// Nút tròn bật/tắt (xanh khi bật) + nhãn 2 dòng — như cụm Wi-Fi/Bluetooth/AirDrop của macOS.
Item {
    id: root
    property int iconCode: 0
    property string label: ""
    property string sublabel: ""
    property bool checked: false
    property bool enabledState: true
    signal toggled()
    signal labelClicked()
    implicitHeight: 38
    width: parent ? parent.width : 140

    Rectangle {
        id: circle
        width: 30; height: 30; radius: 15
        anchors.verticalCenter: parent.verticalCenter
        color: root.checked ? Theme.accent : Theme.fg(cma.containsMouse ? 0.22 : 0.14)
        opacity: root.enabledState ? 1 : 0.4
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Glyph { anchors.centerIn: parent; code: root.iconCode; size: 15; color: root.checked ? "white" : Theme.text }
        MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: root.toggled() }
    }
    Column {
        anchors.left: circle.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        Text {
            textFormat: Text.PlainText
            width: parent.width
            text: root.label
            color: Theme.text
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            textFormat: Text.PlainText
            width: parent.width
            visible: text !== ""
            text: root.sublabel
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 11
            elide: Text.ElideRight
        }
    }
    MouseArea {
        anchors.fill: parent
        anchors.leftMargin: circle.width + 4
        onClicked: root.labelClicked()
    }
}
