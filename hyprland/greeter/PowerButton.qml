import QtQuick

// Nút tròn kính mờ + nhãn bên dưới (Ngủ / Khởi động lại / Tắt máy)
Item {
    id: b
    property string icon: ""
    property string label: ""
    signal clicked()
    width: 84; height: 72

    Rectangle {
        id: disc
        anchors.horizontalCenter: parent.horizontalCenter
        width: 44; height: 44; radius: 22
        color: ma.pressed ? Qt.rgba(1, 1, 1, 0.34) : ma.containsMouse ? Qt.rgba(1, 1, 1, 0.26) : Qt.rgba(1, 1, 1, 0.16)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        Behavior on color { ColorAnimation { duration: 120 } }
        Image {
            anchors.centerIn: parent
            width: 20; height: 20
            source: b.icon
            sourceSize: Qt.size(40, 40)
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: disc.bottom
        anchors.topMargin: 7
        text: b.label
        color: Qt.rgba(1, 1, 1, 0.85)
        font.family: "Inter"
        font.pixelSize: 12
        font.weight: Font.Medium
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
