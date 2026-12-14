import QtQuick
import Quickshell
import Quickshell.Io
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

    // Máy bàn / chỉ có chuột: ẩn các mục chỉ dành cho bàn di chuột (chạm, cử chỉ…)
    property bool hasTouchpad: true
    Process {
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.hasTouchpad = JSON.parse(text).mice.some(m => /touchpad|trackpad/i.test(m.name)) } catch (e) {}
            }
        }
    }

    SHero {
        code: 0xF0741; tint: "#8e8e93"
        title: Tr.t("Trackpad & Mouse", "Chuột & Bàn di chuột")
        text: root.hasTouchpad ? Tr.t("Pointer speed, scrolling and clicking. Changes apply immediately.",
                                      "Tốc độ con trỏ, cuộn và bấm. Thay đổi có hiệu lực ngay.")
                               : Tr.t("No trackpad found: showing mouse settings only.",
                                      "Không thấy bàn di chuột: chỉ hiện cài đặt chuột.")
    }
    SGroup {
        title: Tr.t("Point & Click", "Trỏ & Bấm")
        SRow {
            title: Tr.t("Tracking speed", "Tốc độ di chuyển")
            SSlider {
                implicitWidth: 260
                ticks: 10
                minLabel: Tr.t("Slow", "Chậm"); maxLabel: Tr.t("Fast", "Nhanh")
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
            visible: root.hasTouchpad
            title: Tr.t("Tap to click", "Chạm để bấm")
            MacSwitch {
                checked: SystemConf.getBool("touchpad.tap_to_click", true)
                onToggled: v => SystemConf.set("touchpad.tap_to_click", v ? 1 : 0)
            }
        }
        SRow {
            visible: root.hasTouchpad
            title: Tr.t("Secondary click", "Bấm phụ")
            subtitle: Tr.t("Click or tap with two fingers", "Bấm hoặc chạm bằng hai ngón")
            MacSwitch {
                checked: SystemConf.getBool("touchpad.clickfinger_behavior", true)
                onToggled: v => SystemConf.set("touchpad.clickfinger_behavior", v ? 1 : 0)
            }
        }
        SRow {
            visible: root.hasTouchpad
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
            visible: root.hasTouchpad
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
            visible: root.hasTouchpad
            title: Tr.t("Scrolling speed", "Tốc độ cuộn")
            SSlider {
                implicitWidth: 260
                ticks: 8
                minLabel: Tr.t("Slow", "Chậm"); maxLabel: Tr.t("Fast", "Nhanh")
                value: (root.scroll - 0.2) / 1.8
                onMoved: v => SystemConf.setSoon("touchpad.scroll_factor", (Math.round((0.2 + v * 1.8) * 20) / 20).toFixed(2))
            }
        }
    }
    // ── Cử chỉ tự chọn (hypr/conf/gestures.lua) ──
    readonly property var gestureDefaults: ({
        "3.left": "spaces", "3.right": "spaces", "3.up": "mission_control", "3.down": "hidden_windows",
        "3.pinchin": "none", "3.pinchout": "none",
        "4.left": "spaces", "4.right": "spaces", "4.up": "mission_control", "4.down": "hidden_windows",
        "4.pinchin": "launchpad", "4.pinchout": "none" })
    readonly property var gestureActions: [
        { value: "none", label: Tr.t("Off", "Không làm gì") },
        { value: "spaces", label: Tr.t("Switch Space", "Chuyển Space") },
        { value: "mission_control", label: "Mission Control" },
        { value: "hidden_windows", label: Tr.t("Hidden windows", "Cửa sổ đã ẩn") },
        { value: "launchpad", label: "Launchpad" },
        { value: "spotlight", label: Tr.t("Spotlight search", "Tìm kiếm Spotlight") },
        { value: "notifications", label: Tr.t("Notification Center", "Trung tâm thông báo") },
        { value: "control_center", label: Tr.t("Control Center", "Trung tâm điều khiển") },
        { value: "prev_space", label: Tr.t("Previous Space", "Space trước") },
        { value: "next_space", label: Tr.t("Next Space", "Space sau") },
        { value: "back", label: Tr.t("Go back (in app)", "Lùi lại (trong app)") },
        { value: "forward", label: Tr.t("Go forward (in app)", "Tiến tới (trong app)") },
        { value: "minimize", label: Tr.t("Minimize window", "Thu nhỏ cửa sổ") },
        { value: "zoom", label: Tr.t("Maximize / restore window", "Phóng to / trả cỡ cửa sổ") },
        { value: "fullscreen", label: Tr.t("Full screen", "Toàn màn hình") },
        { value: "close_window", label: Tr.t("Close window", "Đóng cửa sổ") },
        { value: "terminal", label: Tr.t("Open Terminal", "Mở Terminal") },
        { value: "screenshot", label: Tr.t("Screenshot area", "Chụp vùng màn hình") },
        { value: "lock", label: Tr.t("Lock screen", "Khoá màn hình") }
    ]
    readonly property var gestureDirs: [
        { dir: "left", name: Tr.t("Swipe left", "Vuốt sang trái") },
        { dir: "right", name: Tr.t("Swipe right", "Vuốt sang phải") },
        { dir: "up", name: Tr.t("Swipe up", "Vuốt lên") },
        { dir: "down", name: Tr.t("Swipe down", "Vuốt xuống") },
        { dir: "pinchin", name: Tr.t("Pinch in", "Chụm vào") },
        { dir: "pinchout", name: Tr.t("Spread out", "Mở rộng ra") }
    ]
    component GestureGroup: SGroup {
        id: gg
        property int fingers: 3
        Repeater {
            model: root.gestureDirs
            SRow {
                required property var modelData
                readonly property string slot: gg.fingers + "." + modelData.dir
                title: modelData.name
                SSelect {
                    implicitWidth: 240
                    options: root.gestureActions.filter(o => o.value !== "spaces"
                        || modelData.dir === "left" || modelData.dir === "right")
                    value: SystemConf.get("gesture." + slot, root.gestureDefaults[slot])
                    onPicked: v => {
                        if (v === root.gestureDefaults[slot]) SystemConf.unset("gesture." + slot);
                        else SystemConf.set("gesture." + slot, v);
                    }
                }
            }
        }
    }
    GestureGroup {
        visible: root.hasTouchpad
        fingers: 3
        title: Tr.t("Three-Finger Gestures", "Cử chỉ ba ngón")
    }
    GestureGroup {
        visible: root.hasTouchpad
        fingers: 4
        title: Tr.t("Four-Finger Gestures", "Cử chỉ bốn ngón")
        footer: Tr.t("When both left and right are \"Switch Space\", Spaces follow your fingers 1:1.",
                     "Khi cả trái và phải là \"Chuyển Space\", màn hình trượt bám theo tay như macOS.")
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
                for (const g in root.gestureDefaults)
                    if (SystemConf.values["gesture." + g] !== undefined) SystemConf.unset("gesture." + g);
            }
        }
    }
}
