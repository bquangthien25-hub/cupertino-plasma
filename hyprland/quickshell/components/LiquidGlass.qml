import QtQuick
import Quickshell
import qs

// Lớp Liquid Glass (shaders/liquidglass.frag): viền sáng, dải khúc xạ, chiều sâu.
// Đặt làm con ĐẦU TIÊN của tấm kính (dưới nội dung), cùng bo góc:
//     Rectangle { radius: …; color: Theme.glass; LiquidGlass { radius: parent.radius } … }
// Tắt (Cài đặt → Giao diện → Kiểu kính: Mờ) thì không vẽ gì.
ShaderEffect {
    property real radius: Theme.radiusPanel
    property real strength: 1.0
    anchors.fill: parent
    visible: Theme.liquid && width > 0 && height > 0
    // tên uniform không được trùng thuộc tính có sẵn của Item (vd. "size")
    readonly property size boxSize: Qt.size(width, height)
    readonly property real dark: Theme.dark ? 1 : 0
    blending: true
    fragmentShader: Qt.resolvedUrl("../shaders/liquidglass.frag.qsb")
}
