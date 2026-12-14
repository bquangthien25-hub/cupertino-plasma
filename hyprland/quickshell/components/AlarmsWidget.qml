import QtQuick
import qs
import qs.services

// Widget Báo thức: nhỏ = báo thức kế tiếp; vừa = danh sách có công tắc. Bấm = mở app Đồng hồ.
WidgetCard {
    id: root
    readonly property var next: Clock.nextAlarm()
    function two(n) { return String(n).padStart(2, "0") }
    function inText(min) {
        const h = Math.floor(min / 60), m = min % 60;
        return Tr.t("in ", "sau ") + (h > 0 ? h + Tr.t(" h ", " giờ ") : "") + m + Tr.t(" min", " phút");
    }
    Row {
        id: head
        spacing: 6
        Glyph { code: 0xF0020; size: 15; color: Theme.orange }
        Text { textFormat: Text.PlainText; text: Tr.t("Alarm", "Báo thức"); color: Theme.orange; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
    }
    // Nhỏ
    Column {
        visible: root.size === "small"
        anchors.bottom: parent.bottom
        width: parent.width
        Text {
            textFormat: Text.PlainText
            text: root.next ? root.two(root.next.alarm.h) + ":" + root.two(root.next.alarm.m) : "--:--"
            color: Theme.text; font.family: Theme.font; font.pixelSize: 40; font.weight: Font.Light
            font.features: { "tnum": 1 }
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.next ? (root.next.alarm.label || root.inText(root.next.minutes)) : Tr.t("No alarms", "Chưa có báo thức")
            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
        }
    }
    // Vừa
    Column {
        visible: root.size !== "small"
        anchors.top: head.bottom; anchors.topMargin: 6
        width: parent.width
        spacing: 2
        Repeater {
            model: Clock.alarms.slice(0, 3)
            delegate: Item {
                required property var modelData
                width: parent.width; height: 34
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: root.two(parent.modelData.h) + ":" + root.two(parent.modelData.m)
                    color: Theme.text; opacity: parent.modelData.on ? 1 : 0.4
                    font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Light; font.features: { "tnum": 1 }
                }
                Text {
                    x: 80; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 130; elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: parent.modelData.label || Tr.t("Alarm", "Báo thức")
                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                }
                MacSwitch {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    z: 2
                    checked: parent.modelData.on
                    onToggled: v => Clock.updateAlarm(parent.modelData.id, { on: v })
                }
            }
        }
        Text {
            visible: Clock.alarms.length === 0
            textFormat: Text.PlainText
            text: Tr.t("No alarms — click to add", "Chưa có báo thức — bấm để thêm")
            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
        }
    }
}
