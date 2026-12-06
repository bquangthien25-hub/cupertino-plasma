import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

// Một icon trên Dock: phóng to theo con trỏ (size do Dock tính), chấm "đang chạy",
// nhãn tên nổi phía trên khi hover, nảy (bounce) khi khởi chạy app.
Item {
    id: root
    property string iconSource: ""
    property string label: ""
    property bool running: false
    property real size: Theme.dockIcon
    property string badge: ""          // icon nhỏ góc dưới phải (cửa sổ thu nhỏ)
    property bool dimmed: false
    signal clicked(var mouse)

    readonly property bool hovered: ma.containsMouse
    width: size
    height: parent ? parent.height : Theme.dockIconMax

    function bounce() { bounceAnim.restart() }

    Item {
        id: iconBox
        width: root.size
        height: root.size
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        transform: Translate { id: lift; y: 0 }

        // Raster 1 lần ở kích thước lớn nhất rồi chỉ SCALE trên GPU khi phóng to.
        // (Đổi width/height của IconImage sẽ render lại SVG mỗi khung hình → giật.)
        IconImage {
            implicitSize: Theme.dockIconMax
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            transformOrigin: Item.Bottom
            scale: root.size / Theme.dockIconMax
            source: root.iconSource
            asynchronous: true
            mipmap: true
            smooth: true
            opacity: root.dimmed ? 0.85 : 1
        }
        IconImage {
            visible: root.badge !== ""
            width: parent.width * 0.42
            height: width
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            source: root.badge
            mipmap: true
        }
        // nhấn giữ → tối nhẹ như macOS
        Rectangle {
            anchors.fill: parent
            radius: width * 0.22
            color: "black"
            opacity: ma.pressed ? 0.3 : 0
        }
    }

    SequentialAnimation {
        id: bounceAnim
        loops: 2
        NumberAnimation { target: lift; property: "y"; to: -Theme.dockIcon * 0.45; duration: 260; easing.type: Easing.OutQuad }
        NumberAnimation { target: lift; property: "y"; to: 0; duration: 260; easing.type: Easing.InQuad }
    }

    // chấm đang chạy
    Rectangle {
        visible: root.running
        width: 4; height: 4; radius: 2
        color: Theme.fg(0.85)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 3
    }

    // nhãn tên
    Rectangle {
        visible: root.hovered && root.label !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: iconBox.top
        anchors.bottomMargin: 10
        width: tip.implicitWidth + 20
        height: 24
        radius: 7
        color: Theme.glassStrong
        border.width: 1
        border.color: Theme.border
        Text {
            textFormat: Text.PlainText
            id: tip
            anchors.centerIn: parent
            text: root.label
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 12
        }
    }

    MouseArea {
        id: ma
        anchors.fill: iconBox
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: mouse => root.clicked(mouse)
    }
}
