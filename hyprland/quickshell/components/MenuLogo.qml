import QtQuick
import qs
import qs.services

// Logo góc trái Menu Bar theo Prefs.menuLogo (apple | distro | macland | custom). Dùng cả trong Cài đặt để xem trước.
Item {
    id: root
    property string kind: Prefs.menuLogo
    property string path: Prefs.menuLogoPath
    property color color: Theme.text
    property real size: 16
    implicitWidth: size + 2
    implicitHeight: size + 2
    readonly property bool useImage: kind === "macland" || (kind === "custom" && path !== "")
    Glyph {
        anchors.centerIn: parent
        visible: !root.useImage
        code: root.kind === "distro" ? Distro.glyph : 0xF179
        size: root.size
        color: root.color
    }
    Image {
        anchors.centerIn: parent
        visible: root.useImage
        width: root.size + 2; height: root.size + 2
        source: root.kind === "macland" ? "../assets/macland.png" : root.useImage ? "file://" + root.path : ""
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }
}
