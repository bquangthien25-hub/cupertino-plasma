import QtQuick
import qs

// Icon dạng glyph Nerd Font (code point có thể > 0xFFFF).
// Glyph Nerd Font có nét vẽ lệch so với hộp chữ (advance/ascent của font), nên căn giữa
// theo hộp sẽ bị lệch. Ở đây dịch nét vẽ (chỉ phần hiển thị, không đổi kích thước bố cục)
// để TÂM NÉT VẼ trùng tâm hộp: mọi chỗ dùng anchors.centerIn / verticalCenter đều thẳng hàng.
// centerInk: false để giữ vị trí gốc của font.
Text {
    textFormat: Text.PlainText
    id: g
    property int code: 0
    property real size: 15
    property bool centerInk: true
    text: code > 0 ? String.fromCodePoint(code) : ""
    font.family: Theme.iconFont
    font.pixelSize: size
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    renderType: Text.NativeRendering

    TextMetrics { id: tm; font: g.font; text: g.text }
    FontMetrics { id: fm; font: g.font }
    transform: Translate {
        // Theo chiều ngang: ô chữ rộng contentWidth, căn giữa trong hộp → tâm ô = tâm hộp.
        // Tâm nét = tbr.x + tbr.width/2 (tính từ gốc bút ở mép trái ô).
        x: g.centerInk && g.text !== "" ? Math.round(g.contentWidth / 2 - (tm.tightBoundingRect.x + tm.tightBoundingRect.width / 2)) : 0
        // Theo chiều dọc: dòng cao contentHeight, căn giữa; gốc bút ở fm.ascent từ đỉnh dòng.
        y: g.centerInk && g.text !== "" ? Math.round(g.contentHeight / 2 - (fm.ascent + tm.tightBoundingRect.y + tm.tightBoundingRect.height / 2)) : 0
    }
}
