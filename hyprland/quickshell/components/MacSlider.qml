import QtQuick
import qs

// Thanh trượt kiểu Control Center macOS: rãnh dày bo tròn, phần đã chọn màu trắng, icon bên trái.
Item {
    id: root
    property real value: 0.5          // 0..1
    property int iconCode: 0
    signal moved(real value)
    implicitHeight: 24
    implicitWidth: 200

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.14)
        clip: true
        Rectangle {
            width: Math.max(track.height, track.width * Math.min(1, Math.max(0, root.value)))
            height: parent.height
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.92)
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: Theme.animFast } }
            // núm tròn
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: track.height; height: track.height; radius: width / 2
                color: "white"
                border.width: 0.5
                border.color: Qt.rgba(0, 0, 0, 0.15)
            }
        }
        Glyph {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            code: root.iconCode
            size: 13
            color: Qt.rgba(0, 0, 0, 0.55)
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        preventStealing: true
        function apply(x) {
            const v = Math.min(1, Math.max(0, x / width));
            root.moved(v);
        }
        onPressed: mouse => apply(mouse.x)
        onPositionChanged: mouse => { if (pressed) apply(mouse.x) }
        onWheel: wheel => root.moved(Math.min(1, Math.max(0, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
