import QtQuick
import qs

// Phần đầu trang kiểu macOS: icon lớn + tiêu đề + mô tả.
Row {
    id: root
    property int code: 0
    property color tint: "#8e8e93"
    property string title: ""
    property string text: ""
    width: parent ? parent.width : 400
    spacing: 14
    SIcon { code: root.code; tint: root.tint; size: 52; anchors.verticalCenter: parent.verticalCenter }
    Column {
        width: root.width - 66
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text { textFormat: Text.PlainText; text: root.title; color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold }
        Text { textFormat: Text.PlainText; width: parent.width; wrapMode: Text.Wrap; text: root.text; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 }
    }
}
