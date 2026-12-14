import QtQuick
import qs
import qs.components

// Thanh trượt kiểu System Settings macOS: rãnh mảnh 4px, phần đã chọn màu nhấn, núm tròn trắng có bóng.
// Tuỳ chọn: vạch chia (ticks) bên dưới, chữ hai đầu ("Chậm" … "Nhanh"), icon nhỏ / lớn hai bên
// (độ sáng, âm lượng), bắt dính theo bước (steps). Thanh dày kiểu Control Center: components/MacSlider.qml.
Item {
    id: root
    property real value: 0.5          // 0..1
    property int ticks: 0              // số vạch (0 = không vẽ)
    property int steps: 0              // > 1: giá trị bắt dính vào steps mức
    property string minLabel: ""
    property string maxLabel: ""
    property int minIcon: 0            // glyph nhỏ bên trái
    property int maxIcon: 0            // glyph lớn bên phải
    signal moved(real value)

    readonly property bool hasBelow: ticks > 1 || minLabel !== "" || maxLabel !== ""
    readonly property int iconPad: minIcon > 0 ? 22 : 0
    readonly property int iconPadR: maxIcon > 0 ? 24 : 0
    readonly property real v: Math.min(1, Math.max(0, value))
    implicitWidth: 240
    implicitHeight: hasBelow ? 40 : 22

    function emit(x) {
        let t = Math.min(1, Math.max(0, (x - bar.x) / bar.width));
        if (steps > 1) t = Math.round(t * (steps - 1)) / (steps - 1);
        root.moved(t);
    }

    Glyph {
        visible: root.minIcon > 0
        x: 0; y: 11 - height / 2
        code: root.minIcon; size: 12
        color: Theme.textDim
    }
    Glyph {
        visible: root.maxIcon > 0
        x: root.width - 18; y: 11 - height / 2
        code: root.maxIcon; size: 17
        color: Theme.textDim
    }

    Item {
        id: bar
        x: root.iconPad + 10
        width: root.width - root.iconPad - root.iconPadR - 20
        height: 22
        Rectangle {   // rãnh
            anchors.verticalCenter: parent.verticalCenter
            x: -6; width: parent.width + 12; height: 4; radius: 2
            color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
        }
        Rectangle {   // phần đã chọn
            anchors.verticalCenter: parent.verticalCenter
            x: -6; width: 6 + parent.width * root.v; height: 4; radius: 2
            color: Theme.accent
        }
        Repeater {    // vạch chia
            model: root.ticks > 1 ? root.ticks : 0
            Rectangle {
                required property int index
                x: Math.round(bar.width * index / (root.ticks - 1)) - 1
                y: 17
                width: 2; height: 5; radius: 1
                color: Theme.fg(0.28)
            }
        }
        Rectangle {   // bóng núm
            x: knob.x; y: knob.y + 1
            width: knob.width; height: knob.height; radius: width / 2
            color: Qt.rgba(0, 0, 0, Theme.dark ? 0.45 : 0.16)
        }
        Rectangle {
            id: knob
            x: bar.width * root.v - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20; radius: 10
            color: ma.pressed ? "#f2f2f2" : "white"
            border.width: 0.5
            border.color: Qt.rgba(0, 0, 0, 0.2)
            Behavior on x { enabled: !ma.pressed; NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        }
    }
    Text {
        visible: root.minLabel !== ""
        x: bar.x - 6; y: 25
        textFormat: Text.PlainText
        text: root.minLabel
        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 10
    }
    Text {
        visible: root.maxLabel !== ""
        x: bar.x + bar.width + 6 - width; y: 25
        textFormat: Text.PlainText
        text: root.maxLabel
        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 10
    }

    MouseArea {
        id: ma
        x: bar.x - 10; width: bar.width + 20; height: 22
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.emit(mouse.x + x)
        onPositionChanged: mouse => { if (pressed) root.emit(mouse.x + x) }
        onWheel: wheel => {
            const d = root.steps > 1 ? 1 / (root.steps - 1) : 0.05;
            root.moved(Math.min(1, Math.max(0, root.v + (wheel.angleDelta.y > 0 ? d : -d))));
        }
    }
}
