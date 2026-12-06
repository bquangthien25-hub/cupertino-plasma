import QtQuick
import qs

// Nhóm thẻ bo góc chứa các SRow (kiểu "inset grouped" của macOS). Tiêu đề nhỏ phía trên (tuỳ chọn).
Column {
    id: root
    default property alias rows: box.data
    property string title: ""
    property string footer: ""
    width: parent ? parent.width : 400
    spacing: 6
    Text {
        textFormat: Text.PlainText
        visible: root.title !== ""
        leftPadding: 4
        text: root.title
        color: Theme.text
        font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
    }
    Rectangle {
        width: parent.width
        height: box.implicitHeight
        radius: 10
        color: Theme.groupBg
        border.width: 1
        border.color: Theme.groupBorder
        clip: true
        Column { id: box; width: parent.width }
    }
    Text {
        textFormat: Text.PlainText
        visible: root.footer !== ""
        width: parent.width
        leftPadding: 4; rightPadding: 4
        wrapMode: Text.Wrap
        text: root.footer
        color: Theme.textDim
        font.family: Theme.font; font.pixelSize: 11
    }
}
