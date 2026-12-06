import QtQuick
import QtQuick.Controls
import qs
import qs.components

// Nút chọn kiểu pop-up button của macOS: [Giá trị ⌄] → danh sách thả xuống.
// options: [{ value, label }] · value: giá trị đang chọn · picked(value) khi người dùng chọn.
Rectangle {
    id: root
    property var options: []
    property var value
    property string placeholder: "—"
    signal picked(var value)
    property real widest: 0
    readonly property var current: options.find(o => o.value === value)
    implicitWidth: Math.min(260, Math.max(110, label.implicitWidth + 40))
    implicitHeight: 24
    radius: 6
    opacity: enabled ? 1 : 0.45
    color: ma.pressed || pop.visible ? Theme.fg(0.22) : ma.containsMouse ? Theme.fg(0.17) : Theme.fg(0.12)

    Text {
        id: label
        textFormat: Text.PlainText
        anchors.left: parent.left; anchors.leftMargin: 10
        anchors.right: chev.left; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.current ? root.current.label : root.placeholder
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.font; font.pixelSize: 12
    }
    Glyph {
        id: chev
        anchors.right: parent.right; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        code: 0xF0140; size: 14
        color: Theme.textDim
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: pop.visible ? pop.close() : pop.open()
    }

    Popup {
        id: pop
        y: root.height + 4
        x: Math.min(0, root.width - width)
        width: Math.max(root.width, root.widest + 12)
        height: Math.min(list.contentHeight + 12, 320)
        padding: 6
        background: Rectangle {
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            border.width: 1
            border.color: Theme.border
        }
        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: root.options
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
            Component.onCompleted: {
                const i = root.options.findIndex(o => o.value === root.value);
                if (i >= 0) positionViewAtIndex(i, ListView.Center);
            }
            delegate: MenuItem {
                required property var modelData
                width: ListView.view.width
                text: modelData.label
                checked: modelData.value === root.value
                reserveCheck: true
                onTriggered: { pop.close(); if (modelData.value !== root.value) root.picked(modelData.value) }
                Component.onCompleted: root.widest = Math.max(root.widest, implicitTextWidth)
                readonly property real implicitTextWidth: tm.width + 50
                TextMetrics { id: tm; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: modelData.label }
            }
        }
    }
}
