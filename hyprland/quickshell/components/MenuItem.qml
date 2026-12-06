import QtQuick
import qs

// Một dòng trong menu thả xuống (Apple menu…). Highlight xanh khi hover như macOS.
Item {
    id: root
    property string text: ""
    property string shortcut: ""
    property bool separator: false
    property bool checked: false        // dấu ✓ bên trái (lựa chọn đang bật)
    property bool header: false         // dòng chỉ để đọc (tiêu đề / thông tin), không highlight
    property bool bold: false
    property bool dim: false            // chữ mờ (thông tin phụ)
    property bool reserveCheck: false   // chừa chỗ dấu ✓ (danh sách chọn) để chữ thẳng hàng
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
        color: ma.containsMouse && !root.header ? Theme.accent : "transparent"
        Text {
            textFormat: Text.PlainText
            visible: root.checked
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: "✓"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.leftMargin: root.checked || root.reserveCheck || root.parent && root.parent.hasChecks ? 22 : 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.dim ? Theme.textDim : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: root.bold ? Font.DemiBold : Font.Normal
        }
        Text {
            textFormat: Text.PlainText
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
        enabled: !root.separator && !root.header
        hoverEnabled: true
        onClicked: root.triggered()
    }
}
