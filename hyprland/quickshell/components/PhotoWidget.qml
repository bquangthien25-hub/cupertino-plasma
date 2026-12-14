import QtQuick
import qs
import qs.services

// Widget Ảnh: một ảnh bạn chọn, cắt vừa khung bo góc. Chưa chọn: bấm để chọn ảnh.
// Đổi ảnh: chuột phải → Chọn ảnh… (DesktopWidgets mở hộp chọn tệp).
WidgetCard {
    id: root
    pad: 0
    property var cfg: ({})
    signal dataEdited(var cfg)
    signal pickRequested()
    readonly property string path: cfg.path || ""
    onClicked: pickRequested()

    Image {
        anchors.fill: parent
        visible: root.path !== "" && status === Image.Ready
        source: root.path !== "" ? "file://" + root.path : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.width * 2
        sourceSize.height: root.height * 2
        asynchronous: true
    }
    Column {
        anchors.centerIn: parent
        visible: root.path === ""
        spacing: 6
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; code: 0xF02E9; size: 30; color: Theme.textDim }
        Text {
            textFormat: Text.PlainText
            anchors.horizontalCenter: parent.horizontalCenter
            text: Tr.t("Choose a Photo…", "Chọn ảnh…")
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 12
        }
    }
}
