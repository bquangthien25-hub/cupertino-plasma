import QtQuick
import QtQuick.Controls
import qs
import qs.components
import qs.services

// Bảng phụ kiểu macOS (sheet) phủ lên cửa sổ Cài đặt: tiêu đề, nội dung cuộn được (đặt SGroup… bên trong),
// nút "Xong" ở dưới. Dùng cho Phím tắt, Nguồn nhập… (mở bằng ShellState.openSheet(tên)).
Item {
    id: root
    anchors.fill: parent
    default property alias content: body.data
    property string title: ""
    property int panelWidth: 640
    signal done()
    onDone: ShellState.closeSheet()
    Shortcut { sequence: "Escape"; enabled: root.escapeCloses; onActivated: root.done() }
    property bool escapeCloses: true

    Rectangle {   // nền mờ
        anchors.fill: parent
        color: Theme.scrim
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel => wheel.accepted = true; onClicked: root.done() }
    }
    Rectangle {
        id: panel
        width: Math.min(parent.width - 60, root.panelWidth)
        height: Math.min(parent.height - 50, body.implicitHeight + 120)
        anchors.centerIn: parent
        radius: 12
        color: Theme.sheetBg
        border.width: 1
        border.color: Theme.fg(0.12)
        clip: true
        scale: 0.96
        opacity: 0
        Component.onCompleted: { scale = 1; opacity = 1 }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
        MouseArea { anchors.fill: parent }

        Text {
            id: head
            x: 22; y: 18
            textFormat: Text.PlainText
            text: root.title
            color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold
        }
        Flickable {
            id: flick
            x: 20; y: 52
            width: panel.width - 40
            height: panel.height - y - 58
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
            Column { id: body; width: flick.width; spacing: 20 }
        }
        Rectangle { y: panel.height - 52; width: panel.width; height: 1; color: Theme.hairline }
        SButton {
            anchors.right: parent.right; anchors.rightMargin: 20
            anchors.bottom: parent.bottom; anchors.bottomMargin: 14
            primary: true
            text: Tr.t("Done", "Xong")
            onClicked: root.done()
        }
    }
}
