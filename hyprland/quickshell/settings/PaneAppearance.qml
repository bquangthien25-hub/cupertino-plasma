import QtQuick
import qs
import qs.components
import qs.services

// System Settings → Giao diện: Sáng / Tối / Tự động, như macOS.
// Đổi ở đây → shell đổi màu ngay; app GTK/libadwaita, Qt, terminal, ONLYOFFICE, Firefox… được
// đổi theo qua scripts/cupertino-appearance.sh (Appearance.qml gọi mỗi khi chế độ thay đổi).
Column {
    id: root
    spacing: 22

    SHero {
        code: 0xF050E; tint: "#3a3a3c"
        title: Tr.t("Appearance", "Giao diện")
        text: Tr.t("Choose Light, Dark or Auto. Auto switches to Dark in the evening (19:00–7:00).",
                   "Chọn Sáng, Tối hoặc Tự động. Tự động chuyển sang Tối vào buổi tối (19:00–7:00).")
    }

    SGroup {
        Item {
            width: parent.width
            height: 150
            Row {
                anchors.centerIn: parent
                spacing: 26
                Repeater {
                    model: [
                        { id: "light", en: "Light", vi: "Sáng" },
                        { id: "dark", en: "Dark", vi: "Tối" },
                        { id: "auto", en: "Auto", vi: "Tự động" }
                    ]
                    delegate: Column {
                        id: opt
                        required property var modelData
                        readonly property bool sel: Prefs.appearance === modelData.id
                        spacing: 8
                        Rectangle {
                            id: frame
                            width: 96; height: 64; radius: 9
                            color: "transparent"
                            border.width: opt.sel ? 3 : 0
                            border.color: Theme.accent
                            scale: pa.pressed ? 0.94 : 1
                            Behavior on scale { SpringAnimation { spring: 5; damping: 0.35 } }
                            // Ảnh xem trước: cửa sổ thu nhỏ trên hình nền, nửa trái/phải cho Tự động
                            Item {
                                anchors.fill: parent; anchors.margins: 3
                                clip: true
                                Preview { width: parent.width; height: parent.height; dark: opt.modelData.id === "dark" }
                                Item {
                                    visible: opt.modelData.id === "auto"
                                    x: parent.width / 2; width: parent.width / 2; height: parent.height; clip: true
                                    Preview { x: -parent.x; width: parent.parent.width; height: parent.height; dark: true }
                                }
                            }
                            MouseArea { id: pa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Prefs.set("appearance", opt.modelData.id) }
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Tr.t(opt.modelData.en, opt.modelData.vi)
                            color: opt.sel ? Theme.text : Theme.textDim
                            font.family: Theme.font; font.pixelSize: 12
                            font.weight: opt.sel ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }
    }

    SGroup {
        footer: Tr.t("Liquid Glass: clearer panels with light-catching edges, like macOS Tahoe. Frosted: the previous, more opaque look.",
                     "Liquid Glass: kính trong hơn, mép bắt sáng như macOS Tahoe. Mờ: kiểu cũ, đục hơn.")
        SRow {
            title: Tr.t("Glass", "Kiểu kính")
            SSegmented {
                value: Prefs.glassStyle
                options: [{ value: "liquid", label: "Liquid Glass" },
                          { value: "frosted", label: Tr.t("Frosted", "Mờ") }]
                onPicked: v => Prefs.set("glassStyle", v)
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        text: Tr.t("Apps that are already open switch automatically when they support it (GTK 4, terminal, Firefox). Others follow the next time they open.",
                   "App đang mở sẽ tự đổi nếu hỗ trợ (GTK 4, terminal, Firefox). App khác đổi theo ở lần mở tiếp theo.")
        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
    }

    // Cửa sổ mẫu thu nhỏ cho ô chọn
    component Preview: Rectangle {
        property bool dark: false
        radius: 6
        gradient: Gradient {
            GradientStop { position: 0; color: dark ? "#1b2a4e" : "#7fb2f0" }
            GradientStop { position: 1; color: dark ? "#0b1020" : "#d9a7c7" }
        }
        Rectangle {
            x: 12; y: 10; width: parent.width - 24; height: parent.height - 16; radius: 4
            color: dark ? "#2a2a2c" : "#f5f5f7"
            border.width: 1; border.color: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.1)
            Row {
                x: 5; y: 4; spacing: 2.5
                Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]; Rectangle { required property string modelData; width: 4; height: 4; radius: 2; color: modelData } }
            }
            Rectangle { x: 5; y: 12; width: parent.width * 0.3; height: parent.height - 16; radius: 2; color: dark ? "#3a3a3c" : "#e3e3e6" }
            Column {
                x: parent.width * 0.3 + 9; y: 12; spacing: 3
                Repeater { model: 3; Rectangle { width: 22 - index * 4; height: 3; radius: 1.5; color: index === 0 ? "#0a84ff" : (dark ? "#5a5a5e" : "#c7c7cc") } }
            }
        }
    }
}
