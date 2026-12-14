import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.services

// Notification Center kiểu macOS: bấm đồng hồ trên Menu Bar → bảng trượt từ mép phải.
// Trên: thông báo gom theo ứng dụng (Xoá tất cả, Không làm phiền). Dưới: widget.
PanelWindow {
    id: win
    screen: ShellState.focusedScreen
    readonly property bool open: ShellState.notificationCenterOpen
    property bool shown: false
    visible: shown
    onOpenChanged: if (open) shown = true

    anchors { top: true; right: true; bottom: true }
    margins { top: Theme.barHeight + 6; right: 8; bottom: 8 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 360
    color: "transparent"
    WlrLayershell.namespace: "quickshell:notificationcenter"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    // Chỉ nhận chuột ở phần có nội dung, phần trống phía dưới bấm xuyên qua
    mask: Region { item: open ? body : null }

    DeferredGrab {
        want: win.open
        windows: [win]
        onCleared: ShellState.notificationCenterOpen = false
    }

    Item {
        id: slide
        anchors.fill: parent
        focus: win.open
        Keys.onEscapePressed: ShellState.notificationCenterOpen = false
        opacity: win.open ? 1 : 0
        transform: Translate { x: win.open ? 0 : 40; Behavior on x { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } } }
        Behavior on opacity {
            NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic
                onRunningChanged: if (!running && !win.open) win.shown = false }
        }

        Flickable {
            id: body
            width: parent.width
            height: Math.min(parent.height, col.implicitHeight)
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }

            Column {
                id: col
                width: body.width
                spacing: 12

                // ── Tiêu đề thông báo ──
                Item {
                    width: parent.width; height: 26
                    Text {
                        textFormat: Text.PlainText
                        anchors.left: parent.left; anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: Tr.t("Notifications", "Thông báo")
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold
                        style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35)
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        // Không làm phiền
                        Rectangle {
                            width: dndRow.implicitWidth + 18; height: 24; radius: 12
                            color: Notifs.dnd ? Qt.rgba(0.37, 0.36, 0.9, 0.85) : (dndMa.containsMouse ? Theme.tileHover : Theme.glass)
                            border.width: 1; border.color: Theme.border
                            Row {
                                id: dndRow
                                anchors.centerIn: parent
                                spacing: 4
                                Glyph { code: 0xF0594; size: 12 }
                                Text { textFormat: Text.PlainText; text: Tr.t("Focus", "Tập trung"); color: Theme.text; font.family: Theme.font; font.pixelSize: 11 }
                            }
                            MouseArea { id: dndMa; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.dnd = !Notifs.dnd }
                        }
                        Rectangle {
                            visible: Notifs.count > 0
                            width: clr.implicitWidth + 18; height: 24; radius: 12
                            color: clrMa.containsMouse ? Theme.tileHover : Theme.glass
                            border.width: 1; border.color: Theme.border
                            Text { textFormat: Text.PlainText; id: clr; anchors.centerIn: parent; text: Tr.t("Clear All", "Xoá tất cả"); color: Theme.text; font.family: Theme.font; font.pixelSize: 11 }
                            MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.clearAll() }
                        }
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    visible: Notifs.count === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    topPadding: 4; bottomPadding: 6
                    text: Tr.t("No Notifications", "Không có thông báo")
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 12
                }

                // ── Nhóm thông báo theo ứng dụng ──
                Repeater {
                    model: ScriptModel { values: Notifs.groups; objectProp: "app" }
                    delegate: Column {
                        id: group
                        required property var modelData
                        property bool expanded: false
                        readonly property var items: expanded ? modelData.items : modelData.items.slice(0, 1)
                        width: col.width
                        spacing: 6

                        Item {
                            visible: group.modelData.items.length > 1
                            width: parent.width; height: 20
                            Text {
                                textFormat: Text.PlainText
                                anchors.left: parent.left; anchors.leftMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: group.modelData.app
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.right: parent.right; anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: group.expanded ? Tr.t("Show Less", "Thu gọn") : "+" + (group.modelData.items.length - 1)
                                color: Theme.textDim
                                font.family: Theme.font; font.pixelSize: 11
                                MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: group.expanded = !group.expanded }
                            }
                        }

                        Repeater {
                            model: ScriptModel { values: group.items }
                            delegate: Item {
                                id: card
                                required property var modelData
                                required property int index
                                readonly property var n: modelData
                                width: group.width
                                height: bg.height + (stack.visible ? 8 : 0)

                                // Hiệu ứng "chồng thẻ" khi nhóm đang thu gọn
                                Rectangle {
                                    id: stack
                                    visible: !group.expanded && group.modelData.items.length > 1
                                    x: 10; width: parent.width - 20
                                    y: bg.height - 30; height: 38
                                    radius: Theme.radiusPanel
                                    color: Theme.glass
                                    LiquidGlass { radius: parent.radius }
                                    border.width: 1; border.color: Theme.border
                                    opacity: 0.7
                                }
                                Rectangle {
                                    id: bg
                                    width: parent.width
                                    height: Math.max(62, content.implicitHeight + 22)
                                    radius: Theme.radiusPanel
                                    color: Theme.glass
                                    LiquidGlass { radius: parent.radius }
                                    border.width: 1; border.color: Theme.border
                                    HoverHandler { id: hov }

                                    NotifIcon {   // ảnh mất (tệp đã xoá) → icon app, không hiện ô tím-đen
                                        id: icon
                                        x: 12; y: 12; width: 36; height: 36
                                        image: card.n.image
                                        appIcon: card.n.appIcon
                                    }
                                    Column {
                                        id: content
                                        anchors.left: icon.right; anchors.leftMargin: 10
                                        anchors.right: parent.right; anchors.rightMargin: 12
                                        y: 11
                                        spacing: 2
                                        Item {
                                            width: parent.width; height: t.implicitHeight
                                            Text {
                                                textFormat: Text.PlainText
                                                id: t
                                                width: parent.width - ago.width - 6
                                                text: card.n.summary || card.n.appName
                                                elide: Text.ElideRight
                                                color: Theme.text
                                                font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                                            }
                                            Text {
                                                textFormat: Text.PlainText
                                                id: ago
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
                                            maximumLineCount: group.expanded || group.modelData.items.length === 1 ? 4 : 2
                                            elide: Text.ElideRight
                                            color: Theme.fg(0.8)
                                            font.family: Theme.font; font.pixelSize: 12
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        z: -1
                                        onClicked: {
                                            if (!group.expanded && group.modelData.items.length > 1) group.expanded = true;
                                            else { Notifs.activate(card.n); ShellState.notificationCenterOpen = false; }
                                        }
                                    }
                                    // ✕ khi hover: xoá thẻ (nhóm thu gọn: xoá cả nhóm)
                                    Rectangle {
                                        visible: hov.hovered
                                        x: -6; y: -6
                                        width: 20; height: 20; radius: 10
                                        color: Theme.glassStrong
                                        border.width: 1; border.color: Theme.border
                                        Glyph { anchors.centerIn: parent; code: 0xF00D; size: 10 }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                if (!group.expanded && group.modelData.items.length > 1) Notifs.clearApp(group.modelData.app);
                                                else Notifs.dismiss(card.n);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Widget ──
                Item { width: 1; height: 4 }
                WeatherWidget { size: "medium"; anchors.horizontalCenter: parent.horizontalCenter }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 16
                    CalendarWidget {}
                    BatteryWidget { id: batteries }
                    ClockWidget { visible: !batteries.visible }     // máy không có pin: đồng hồ thay chỗ
                }
            }
        }
    }
}
