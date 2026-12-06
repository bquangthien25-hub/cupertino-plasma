import QtQuick
import qs

// Icon dạng glyph Nerd Font (code point có thể > 0xFFFF).
Text {
    property int code: 0
    property real size: 15
    text: code > 0 ? String.fromCodePoint(code) : ""
    font.family: Theme.iconFont
    font.pixelSize: size
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    renderType: Text.NativeRendering
}
