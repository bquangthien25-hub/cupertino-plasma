import QtQuick
import qs
import qs.components

// Icon vuông bo góc nhiều màu kiểu System Settings macOS (gradient nhẹ từ trên xuống).
Rectangle {
    id: root
    property color tint: "#8e8e93"
    property int code: 0
    property int size: 22
    width: size; height: size
    radius: size * 0.26
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.lighter(root.tint, 1.18) }
        GradientStop { position: 1; color: root.tint }
    }
    border.width: 0.5
    border.color: Qt.rgba(1, 1, 1, 0.12)
    Glyph {   // Glyph tự căn tâm nét vẽ vào giữa
        anchors.centerIn: parent
        code: root.code
        size: root.size * 0.62
        color: "white"
    }
}
