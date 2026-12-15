import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.services

// Banner thông báo góc trên bên phải kiểu macOS. Máy chủ thông báo + lịch sử nằm ở
// services/Notifs.qml; banner hết giờ chỉ ẩn đi, thông báo vẫn còn trong Notification Center.
Scope {
    id: root

    PanelWindow {
        id: win
        screen: ShellState.focusedScreen
        visible: Notifs.banners.length > 0 && !ShellState.notificationCenterOpen
        anchors { top: true; right: true }
        margins { top: 6; right: 10 }
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        implicitWidth: 370
        implicitHeight: Math.max(1, list.implicitHeight)
        color: "transparent"
        WlrLayershell.namespace: "quickshell:notifications"
        WlrLayershell.layer: WlrLayer.Overlay

        Column {
            id: list
            width: parent.width
            spacing: 8
            Repeater {
                model: ScriptModel { values: Notifs.banners.slice(0, 4) }
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var n: modelData
                    width: list.width
                    height: Math.max(64, content.implicitHeight + 22)
                    radius: Theme.radiusPanel
                    color: Theme.glass
                    LiquidGlass { radius: parent.radius }
                    border.width: 1
                    border.color: Theme.border
                    opacity: 0
                    Component.onCompleted: opacity = 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }

                    Timer {
                        running: !hover.hovered && card.n.urgency !== NotificationUrgency.Critical
                        interval: card.n.expireTimeout > 0 ? card.n.expireTimeout : 5000
                        onTriggered: Notifs.unbanner(card.n)
                    }
                    HoverHandler { id: hover }

                    NotifIcon {   // ảnh mất (tệp đã xoá) → icon app, không hiện ô tím-đen
                        id: appIcon
                        x: 12; y: 12
                        width: 38; height: 38
                        image: card.n.image
                        appIcon: card.n.appIcon
                    }
                    Column {
                        id: content
                        anchors.left: appIcon.right; anchors.leftMargin: 10
                        anchors.right: parent.right; anchors.rightMargin: 14
                        y: 11
                        spacing: 2
                        Item {
                            width: parent.width; height: title.implicitHeight
                            Text {
                                textFormat: Text.PlainText
                                id: title
                                width: parent.width - when.width - 6
                                text: card.n.summary || card.n.appName
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                            }
                            Text {
                                textFormat: Text.PlainText
                                id: when
                                anchors.right: parent.right
                                text: Notifs.ago(card.n)
                                color: Theme.textDim
                                font.family: Theme.font; font.pixelSize: 11
                            }
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: Notifs.safeBody(card.n.body)
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            color: Theme.fg(0.8)
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        Row {
                            visible: card.n.actions.length > 0
                            topPadding: 4
                            spacing: 6
                            Repeater {
                                model: card.n.actions.slice(0, 3)   // tối đa 3 nút, mỗi nút tối đa 120 px
                                delegate: Rectangle {
                                    required property var modelData
                                    width: Math.min(at.implicitWidth, 102) + 18; height: 24; radius: 7
                                    color: am.containsMouse ? Theme.tileHover : Theme.tile
                                    Text { textFormat: Text.PlainText; id: at; anchors.centerIn: parent; width: Math.min(implicitWidth, 102); elide: Text.ElideRight; text: modelData.text; color: Theme.text; font.family: Theme.font; font.pixelSize: 12 }
                                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.invoke() }
                                }
                            }
                        }
                    }
                    // nút đóng ✕ góc trên trái khi hover (như macOS)
                    Rectangle {
                        visible: hover.hovered
                        x: -6; y: -6
                        width: 20; height: 20; radius: 10
                        color: Theme.glassStrong
                        border.width: 1; border.color: Theme.border
                        Glyph { anchors.centerIn: parent; code: 0xF00D; size: 10 }
                        MouseArea { anchors.fill: parent; onClicked: Notifs.dismiss(card.n) }
                    }
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        onClicked: { Notifs.unbanner(card.n); Notifs.activate(card.n) }
                    }
                }
            }
        }
    }
}
