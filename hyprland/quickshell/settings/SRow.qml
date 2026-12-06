import QtQuick
import qs
import qs.components

// Một dòng trong SGroup: [icon] tiêu đề / phụ đề ............ [nội dung phải] [›]
// Vạch ngăn mảnh ở trên (trừ dòng đầu). Đặt clickable: true để có hover + chevron.
Item {
    id: root
    default property alias trailing: right.data
    property string title: ""
    property string subtitle: ""
    property color titleColor: Theme.text
    property int iconCode: 0
    property color iconTint: "#8e8e93"
    property url iconSource: ""
    property bool clickable: false
    property bool chevron: clickable
    property bool selected: false
    signal clicked()
    width: parent ? parent.width : 400
    implicitHeight: Math.max(subtitle !== "" ? 50 : 40, right.implicitHeight + 12)
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        color: ma.containsMouse && root.clickable ? Theme.fg(0.04) : "transparent"
    }
    Rectangle {   // vạch ngăn
        visible: root.y > 0
        x: root.iconCode > 0 || root.iconSource != "" ? 44 : 12
        width: parent.width - x - 12
        height: 1
        color: Theme.fg(0.07)
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.clickable
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
    Row {
        id: left
        anchors.left: parent.left; anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        SIcon { visible: root.iconCode > 0; code: root.iconCode; tint: root.iconTint; size: 22; anchors.verticalCenter: parent.verticalCenter }
        Image {
            visible: root.iconSource != ""
            source: root.iconSource
            width: 22; height: 22; sourceSize: Qt.size(44, 44)
            anchors.verticalCenter: parent.verticalCenter
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                textFormat: Text.PlainText
                text: root.title
                color: root.titleColor
                width: Math.min(implicitWidth, root.width - right.width - 110)
                elide: Text.ElideRight
                font.family: Theme.font; font.pixelSize: 13
                font.weight: root.selected ? Font.DemiBold : Font.Normal
            }
            Text {
                textFormat: Text.PlainText
                visible: root.subtitle !== ""
                text: root.subtitle
                color: Theme.textDim
                width: Math.min(implicitWidth, root.width - right.width - 110)
                elide: Text.ElideRight
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
    Row {
        id: right
        anchors.right: chev.visible ? chev.left : parent.right
        anchors.rightMargin: chev.visible ? 8 : 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
    }
    Glyph {
        id: chev
        visible: root.chevron
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        code: 0xF0142; size: 16
        color: Theme.textFaint
    }
}
