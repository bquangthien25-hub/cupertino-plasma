import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.services

// Banner thông báo góc trên bên phải kiểu macOS. Quickshell làm notification daemon
// (org.freedesktop.Notifications) — chỉ chạy trong session Hyprland, không ảnh hưởng GNOME.
Scope {
    id: root

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => { n.tracked = true; }
    }

    PanelWindow {
        id: win
        screen: ShellState.focusedScreen
        visible: server.trackedNotifications.values.length > 0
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
                model: ScriptModel { values: server.trackedNotifications.values.slice(-4).reverse() }
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var n: modelData
                    width: list.width
                    height: Math.max(64, content.implicitHeight + 22)
                    radius: Theme.radiusPanel
                    color: Theme.glass
                    border.width: 1
                    border.color: Theme.border
                    opacity: 0
                    Component.onCompleted: opacity = 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }

                    Timer {
                        running: !hover.hovered && card.n.urgency !== NotificationUrgency.Critical
                        interval: card.n.expireTimeout > 0 ? card.n.expireTimeout : 5000
                        onTriggered: card.n.expire()
                    }
                    HoverHandler { id: hover }

                    IconImage {
                        id: appIcon
                        x: 12; y: 12
                        width: 38; height: 38
                        source: card.n.image !== "" ? card.n.image
                            : card.n.appIcon !== "" ? Quickshell.iconPath(card.n.appIcon, "dialog-information")
                            : Quickshell.iconPath("dialog-information")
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
                                id: title
                                width: parent.width - when.width - 6
                                text: card.n.summary || card.n.appName
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                            }
                            Text {
                                id: when
                                anchors.right: parent.right
                                text: Tr.t("now", "bây giờ")
                                color: Theme.textDim
                                font.family: Theme.font; font.pixelSize: 11
                            }
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: card.n.body
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            color: Qt.rgba(1, 1, 1, 0.8)
                            font.family: Theme.font; font.pixelSize: 12
                        }
                        Row {
                            visible: card.n.actions.length > 0
                            topPadding: 4
                            spacing: 6
                            Repeater {
                                model: card.n.actions
                                delegate: Rectangle {
                                    required property var modelData
                                    width: at.implicitWidth + 18; height: 24; radius: 7
                                    color: am.containsMouse ? Theme.tileHover : Theme.tile
                                    Text { id: at; anchors.centerIn: parent; text: modelData.text; color: Theme.text; font.family: Theme.font; font.pixelSize: 12 }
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
                        MouseArea { anchors.fill: parent; onClicked: card.n.dismiss() }
                    }
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        onClicked: {
                            const def = card.n.actions.find(a => a.identifier === "default");
                            if (def) def.invoke(); else card.n.dismiss();
                        }
                    }
                }
            }
        }
    }
}
