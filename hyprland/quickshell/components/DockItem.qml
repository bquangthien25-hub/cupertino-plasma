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
    property int windowCount: running ? 1 : 0   // số cửa sổ → số chấm (tối đa 4)
    property real size: Theme.dockIcon
    property string badge: ""          // icon nhỏ góc dưới phải (cửa sổ thu nhỏ)
    property bool dimmed: false
    // đang mở app (chưa có cửa sổ): nảy liên tục, dừng ở cuối nhịp đang chạy khi cửa sổ xuất hiện
    property bool launching: false
    // Stack (thư mục Tải về): [{ path, mime }] tệp mới nhất → icon thành chồng tệp xếp nghiêng như
    // macOS (ảnh hiện thumbnail thật). Rỗng → icon thường.
    property var stack: []
    property bool dropHover: false      // đang kéo tệp lên icon này → sáng lên, phóng nhẹ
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
            visible: root.stack.length === 0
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
        // Chồng tệp (tệp mới nhất ở trên cùng)
        Repeater {
            model: root.stack.slice(0, 3).reverse()
            delegate: Item {
                required property var modelData
                required property int index
                readonly property int depth: Math.min(root.stack.length, 3) - 1 - index   // 0 = trên cùng
                readonly property bool isImage: /^image\/(png|jpe?g|webp|gif|bmp)$/.test(modelData.mime)
                width: iconBox.width * 0.78
                height: width
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: iconBox.height * 0.06 + depth * iconBox.height * 0.03
                rotation: [0, -9, 8][depth]
                transformOrigin: Item.Bottom
                Rectangle {   // khung ảnh trắng như ảnh in
                    anchors.fill: parent
                    visible: parent.isImage
                    radius: 3
                    color: "white"
                    border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.15)
                    Image {
                        anchors.fill: parent; anchors.margins: parent.width * 0.06
                        source: parent.parent.isImage ? "file://" + modelData.path : ""
                        sourceSize.width: 160; sourceSize.height: 160
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        clip: true
                    }
                }
                IconImage {
                    anchors.fill: parent
                    visible: !parent.isImage
                    source: modelData.mime === "inode/directory" ? Quickshell.iconPath("folder")
                        : Quickshell.iconPath((modelData.mime || "").replace("/", "-"), Quickshell.iconPath("text-x-generic"))
                    mipmap: true
                }
            }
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
        // đang kéo tệp lên: viền sáng
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: width * 0.24
            color: Qt.rgba(1, 1, 1, 0.12)
            border.width: 2
            border.color: Theme.accent
            visible: root.dropHover
        }
    }

    SequentialAnimation {
        id: bounceAnim
        loops: 2
        NumberAnimation { target: lift; property: "y"; to: -Theme.dockIcon * 0.45; duration: 260; easing.type: Easing.OutQuad }
        NumberAnimation { target: lift; property: "y"; to: 0; duration: 260; easing.type: Easing.InQuad }
    }
    SequentialAnimation {
        running: root.launching
        loops: Animation.Infinite
        alwaysRunToEnd: true
        NumberAnimation { target: lift; property: "y"; to: -Theme.dockIcon * 0.45; duration: 260; easing.type: Easing.OutQuad }
        NumberAnimation { target: lift; property: "y"; to: 0; duration: 260; easing.type: Easing.InQuad }
    }

    // chấm đang chạy: mỗi cửa sổ một chấm (kể cả cửa sổ đã thu nhỏ), tối đa 4
    Row {
        visible: root.running
        spacing: 3
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 3
        Repeater {
            model: Math.min(4, Math.max(1, root.windowCount))
            Rectangle { width: 4; height: 4; radius: 2; color: Theme.fg(0.85) }
        }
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
