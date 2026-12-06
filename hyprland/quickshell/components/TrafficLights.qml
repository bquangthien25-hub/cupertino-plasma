import QtQuick
import qs

// Ba nút đèn giao thông macOS (đỏ đóng · vàng thu nhỏ · xanh phóng to) cho cửa sổ do
// Quickshell tự vẽ. Ký hiệu × − + chỉ hiện khi rê chuột vào cụm nút; cửa sổ không focus:
// nút xám (đặt active: false).
Row {
    id: root
    property bool active: true
    signal closeClicked()
    signal minimizeClicked()
    signal zoomClicked()
    spacing: 8
    HoverHandler { id: hov }

    component Light: Rectangle {
        id: l
        property color on: "#ff5f57"
        property string sym: ""
        signal clicked()
        width: 12; height: 12; radius: 6
        color: root.active || hov.hovered ? (lm.pressed ? Qt.darker(on, 1.25) : on) : Theme.fg(0.2)
        border.width: 0.5
        border.color: Qt.rgba(0, 0, 0, 0.25)
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -0.5
            visible: hov.hovered
            text: l.sym
            color: Qt.rgba(0, 0, 0, 0.6)
            font.pixelSize: 10; font.weight: Font.Black
        }
        MouseArea { id: lm; anchors.fill: parent; anchors.margins: -2; onClicked: l.clicked() }
    }
    Light { on: "#ff5f57"; sym: "×"; onClicked: root.closeClicked() }
    Light { on: "#febc2e"; sym: "−"; onClicked: root.minimizeClicked() }
    Light { on: "#28c840"; sym: "+"; onClicked: root.zoomClicked() }
}
