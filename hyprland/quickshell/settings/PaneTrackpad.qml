import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Chuột & Bàn di chuột. Ghi system.conf, Hyprland áp dụng ngay (hypr/conf/user.lua).
// Mặc định khớp hypr/conf/input.lua.
Column {
    id: root
    spacing: 22

    readonly property real speed: SystemConf.getNum("input.sensitivity", 0)            // -1..1
    readonly property real scroll: SystemConf.getNum("touchpad.scroll_factor", 0.8)    // 0.2..2

    SHero {
        code: 0xF0741; tint: "#8e8e93"
        title: Tr.t("Trackpad & Mouse", "Chuột & Bàn di chuột")
        text: Tr.t("Pointer speed, scrolling and clicking. Changes apply immediately.",
                   "Tốc độ con trỏ, cuộn và bấm. Thay đổi có hiệu lực ngay.")
    }
    SGroup {
        title: Tr.t("Point & Click", "Trỏ & Bấm")
        SRow {
            title: Tr.t("Tracking speed", "Tốc độ di chuyển")
            subtitle: (root.speed > 0 ? "+" : "") + root.speed.toFixed(2)
            MacSlider {
                implicitWidth: 240
                value: (root.speed + 1) / 2
                onMoved: v => SystemConf.setSoon("input.sensitivity", (Math.round((v * 2 - 1) * 20) / 20).toFixed(2))
            }
        }
        SRow {
            title: Tr.t("Pointer acceleration", "Tăng tốc con trỏ")
            subtitle: Tr.t("Off = the pointer moves exactly as far as your hand", "Tắt = con trỏ đi đúng quãng tay di chuyển")
            MacSwitch {
                checked: SystemConf.get("input.accel_profile", "adaptive") === "adaptive"
                onToggled: v => SystemConf.set("input.accel_profile", v ? "adaptive" : "flat")
            }
        }
        SRow {
            title: Tr.t("Tap to click", "Chạm để bấm")
            MacSwitch {
                checked: SystemConf.getBool("touchpad.tap_to_click", true)
                onToggled: v => SystemConf.set("touchpad.tap_to_click", v ? 1 : 0)
            }
        }
        SRow {
            title: Tr.t("Secondary click", "Bấm phụ")
            subtitle: Tr.t("Click or tap with two fingers", "Bấm hoặc chạm bằng hai ngón")
            MacSwitch {
                checked: SystemConf.getBool("touchpad.clickfinger_behavior", true)
                onToggled: v => SystemConf.set("touchpad.clickfinger_behavior", v ? 1 : 0)
            }
        }
        SRow {
            title: Tr.t("Ignore trackpad while typing", "Bỏ qua bàn di chuột khi đang gõ")
            MacSwitch {
                checked: SystemConf.getBool("touchpad.disable_while_typing", true)
                onToggled: v => SystemConf.set("touchpad.disable_while_typing", v ? 1 : 0)
            }
        }
    }
    SGroup {
        title: Tr.t("Scroll & Zoom", "Cuộn & Thu phóng")
        SRow {
            title: Tr.t("Natural scrolling (trackpad)", "Cuộn tự nhiên (bàn di chuột)")
            subtitle: Tr.t("Content tracks finger movement", "Nội dung chạy theo ngón tay")
            MacSwitch {
                checked: SystemConf.getBool("touchpad.natural_scroll", true)
                onToggled: v => SystemConf.set("touchpad.natural_scroll", v ? 1 : 0)
            }
        }
        SRow {
            title: Tr.t("Natural scrolling (mouse)", "Cuộn tự nhiên (chuột)")
            MacSwitch {
                checked: SystemConf.getBool("input.natural_scroll", false)
                onToggled: v => SystemConf.set("input.natural_scroll", v ? 1 : 0)
            }
        }
        SRow {
            title: Tr.t("Scrolling speed", "Tốc độ cuộn")
            subtitle: root.scroll.toFixed(2) + "×"
            MacSlider {
                implicitWidth: 240
                value: (root.scroll - 0.2) / 1.8
                onMoved: v => SystemConf.setSoon("touchpad.scroll_factor", (Math.round((0.2 + v * 1.8) * 20) / 20).toFixed(2))
            }
        }
    }
    SGroup {
        title: Tr.t("More Gestures", "Cử chỉ khác")
        footer: Tr.t("Gestures work with three or four fingers.", "Cử chỉ dùng được với ba hoặc bốn ngón.")
        Repeater {
            model: [
                [Tr.t("Swipe between Spaces", "Vuốt giữa các Space"), Tr.t("Swipe left or right", "Vuốt trái hoặc phải")],
                ["Mission Control", Tr.t("Swipe up", "Vuốt lên")],
                [Tr.t("Hidden windows", "Cửa sổ đã ẩn"), Tr.t("Swipe down", "Vuốt xuống")],
                ["Launchpad", Tr.t("Pinch with thumb and three fingers", "Chụm ngón cái và ba ngón")]
            ]
            SRow {
                required property var modelData
                title: modelData[0]
                Text { textFormat: Text.PlainText; text: modelData[1]; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 }
            }
        }
    }
    Row {
        anchors.right: parent.right
        SButton {
            text: Tr.t("Restore Defaults", "Khôi phục mặc định")
            onClicked: {
                for (const k of ["input.sensitivity", "input.accel_profile", "input.natural_scroll", "touchpad.tap_to_click",
                                 "touchpad.clickfinger_behavior", "touchpad.disable_while_typing",
                                 "touchpad.natural_scroll", "touchpad.scroll_factor"])
                    if (SystemConf.values[k] !== undefined) SystemConf.unset(k);
            }
        }
    }
}
