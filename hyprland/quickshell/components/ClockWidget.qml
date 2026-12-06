import QtQuick
import qs
import qs.services

// Widget Đồng hồ kim kiểu macOS: mặt trắng, kim đen, kim giây cam, tên thành phố bên dưới.
WidgetCard {
    id: root
    pad: 10
    property date now: new Date()
    Timer { interval: 1000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    readonly property real h: now.getHours() % 12 + now.getMinutes() / 60
    readonly property real m: now.getMinutes() + now.getSeconds() / 60
    readonly property real s: now.getSeconds()

    Rectangle {
        id: face
        anchors.horizontalCenter: parent.horizontalCenter
        width: 124; height: 124; radius: 62
        color: "#f5f5f7"
        // vạch giờ
        Repeater {
            model: 12
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 30
                Rectangle {
                    x: face.width / 2 - width / 2; y: 5
                    width: index % 3 === 0 ? 3 : 1.5; height: index % 3 === 0 ? 9 : 6
                    color: index % 3 === 0 ? "#1c1c1e" : "#8e8e93"
                }
            }
        }
        // số 12 / 3 / 6 / 9
        Repeater {
            model: [12, 3, 6, 9]
            Text {
                textFormat: Text.PlainText
                required property var modelData
                required property int index
                readonly property real a: index * Math.PI / 2
                x: face.width / 2 + Math.sin(a) * 41 - width / 2
                y: face.height / 2 - Math.cos(a) * 41 - height / 2
                text: modelData
                color: "#1c1c1e"
                font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
            }
        }
        // Kim: gốc quay ở tâm mặt đồng hồ (đuôi kim thò ra 8px như kim thật)
        component Hand: Rectangle {
            id: hand
            property real angle: 0
            property real len: 40
            x: face.width / 2 - width / 2
            y: face.height / 2 - len
            height: len + 8
            radius: width / 2
            transform: Rotation { origin.x: hand.width / 2; origin.y: hand.len; angle: hand.angle }
        }
        Hand { width: 4.5; len: 32; color: "#1c1c1e"; angle: root.h * 30 }
        Hand { width: 3.5; len: 48; color: "#1c1c1e"; angle: root.m * 6 }
        Hand { width: 1.5; len: 52; color: Theme.orange; angle: root.s * 6 }
        Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Theme.orange; border.width: 2; border.color: "#1c1c1e" }
    }
    Text {
        textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        text: Weather.enabled && Weather.city !== "" ? Weather.city : Qt.formatDate(root.now, "ddd d")
        color: Theme.textDim
        font.family: Theme.font; font.pixelSize: 10; font.weight: Font.DemiBold
    }
}
