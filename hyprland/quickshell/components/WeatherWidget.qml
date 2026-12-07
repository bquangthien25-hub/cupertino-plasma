import QtQuick
import qs
import qs.services

// Widget Thời tiết kiểu macOS: nền xanh trời (ngày) / xanh đêm, nhiệt độ lớn, cao/thấp.
// size "medium": thêm dự báo 5 mốc giờ tới.
WidgetCard {
    id: root
    visible: Weather.enabled
    pad: 14
    gradient: Gradient {
        GradientStop { position: 0; color: Weather.night ? "#1c2a4a" : (Weather.kind(Weather.code) === "clear" ? "#2f7fd6" : "#5a7894") }
        GradientStop { position: 1; color: Weather.night ? "#0d1426" : (Weather.kind(Weather.code) === "clear" ? "#68b2ef" : "#8aa3b8") }
    }

    Column {
        id: left
        width: root.size === "medium" ? 120 : parent.width
        spacing: 0
        Row {
            spacing: 3
            Text {
                textFormat: Text.PlainText
                text: Weather.city || Tr.t("Weather", "Thời tiết")
                width: Math.min(implicitWidth, left.width - 14)
                elide: Text.ElideRight
                color: "white"
                font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
            }
            Glyph { code: 0xF0390; size: 10; color: "white"; anchors.verticalCenter: parent.verticalCenter; visible: Weather.location === "" }
        }
        Text {
            textFormat: Text.PlainText
            text: Weather.ready ? Weather.temp + "°" : "--"
            color: "white"
            font.family: Theme.font; font.pixelSize: 44; font.weight: Font.Light
        }
    }
    Column {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: left.width
        spacing: 1
        Glyph { code: Weather.glyph(Weather.code, Weather.night); size: 18; color: "white"; horizontalAlignment: Text.AlignLeft }
        Text {
            textFormat: Text.PlainText
            text: Weather.ready ? Weather.desc : Tr.t("Loading…", "Đang tải…")
            width: parent.width; elide: Text.ElideRight
            color: "white"
            font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
        }
        Text {
            textFormat: Text.PlainText
            visible: Weather.ready
            text: Tr.t("H:", "C:") + Weather.high + "°  " + Tr.t("L:", "T:") + Weather.low + "°"
            color: Qt.rgba(1, 1, 1, 0.85)
            font.family: Theme.font; font.pixelSize: 11
        }
    }

    // Dự báo theo giờ (chỉ cỡ medium)
    Row {
        visible: root.size === "medium" && Weather.ready
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        spacing: 12
        Repeater {
            model: Weather.hourly
            Column {
                required property var modelData
                spacing: 6
                Text { textFormat: Text.PlainText; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hour; color: Qt.rgba(1, 1, 1, 0.8); font.family: Theme.font; font.pixelSize: 11 }
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; code: Weather.glyph(modelData.code, modelData.night); size: 17; color: "white" }
                Text { textFormat: Text.PlainText; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.temp + "°"; color: "white"; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
        }
    }
}
