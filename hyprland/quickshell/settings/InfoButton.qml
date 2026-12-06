import QtQuick
import qs
import qs.components

// Nút ⓘ tròn nhỏ (mở chi tiết), như ở danh sách mạng của macOS.
Item {
    id: root
    signal clicked()
    implicitWidth: 22; implicitHeight: 22
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    Glyph {
        anchors.centerIn: parent
        code: 0xF02FD   // information-outline
        size: 18
        color: ma.pressed ? Theme.text : ma.containsMouse ? Theme.accent : Theme.textDim
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
