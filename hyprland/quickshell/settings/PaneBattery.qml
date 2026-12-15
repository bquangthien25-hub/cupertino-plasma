import QtQuick
import Quickshell.Services.UPower
import qs
import qs.components
import qs.services

// System Settings → Pin
Column {
    id: root
    spacing: 22
    readonly property var bat: UPower.displayDevice
    readonly property int pct: bat ? Math.round(bat.percentage > 1 ? bat.percentage : bat.percentage * 100) : 0
    readonly property bool charging: bat && (bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.PendingCharge)
    function hm(sec) { const m = Math.round(sec / 60); return Math.floor(m / 60) + " h " + (m % 60) + " min" }
    Component.onCompleted: SysInfo.refresh()

    SHero {
        code: 0xF0079; tint: "#30d158"
        title: Tr.t("Battery", "Pin") + " · " + root.pct + "%"
        text: !root.bat || !root.bat.isPresent ? Tr.t("No battery", "Không có pin")
            : root.bat.state === UPowerDeviceState.FullyCharged ? Tr.t("Fully charged", "Đã sạc đầy")
            : root.charging ? Tr.t("Charging", "Đang sạc") + (root.bat.timeToFull > 0 ? " · " + Tr.t("full in ", "đầy sau ") + root.hm(root.bat.timeToFull) : "")
            : (root.bat.timeToEmpty > 0 ? root.hm(root.bat.timeToEmpty) + Tr.t(" remaining", " còn lại") : Tr.t("On battery", "Đang dùng pin"))
              + (Math.abs(root.bat.changeRate) > 0.05 ? " · " + Math.abs(root.bat.changeRate).toFixed(1) + " W" : "")
    }

    // Thanh mức pin lớn
    Rectangle {
        width: parent.width; height: 14; radius: 7
        color: Theme.fg(0.08)
        Rectangle {
            width: parent.width * root.pct / 100; height: parent.height; radius: 7
            color: root.pct <= 20 && !root.charging ? Theme.red : Theme.green
        }
    }

    SGroup {
        title: Tr.t("Energy Mode", "Chế độ năng lượng")
        footer: Tr.t("Low Power reduces energy usage; High Power lets the system run at full speed (uses more battery and fan).",
                     "Tiết kiệm pin giảm tiêu thụ điện; Hiệu năng cao cho máy chạy hết tốc độ (tốn pin, quạt kêu hơn).")
                + " " + (SysInfo.onAC ? Tr.t("High Power turns off when you unplug.", "Rút sạc thì Hiệu năng cao tự tắt.")
                                      : Tr.t("Plug in the power adapter to use High Power.", "Cắm sạc để bật Hiệu năng cao."))
        SRow {
            title: Tr.t("Mode", "Chế độ")
            SSegmented {
                value: SysInfo.powerMode
                options: [
                    { value: "low", label: Tr.t("Low Power", "Tiết kiệm") },
                    { value: "balanced", label: Tr.t("Automatic", "Tự động") },
                    { value: "performance", label: Tr.t("High Power", "Hiệu năng cao") }
                ]
                onPicked: v => SysInfo.setPowerMode(v)
            }
        }
    }
    SGroup {
        title: Tr.t("Battery Saver", "Tiết kiệm điện")
        footer: Tr.t("On battery, the built-in display drops from a high refresh rate to 60 Hz and effects get lighter. Plug in to get them back. A refresh rate you set to 60 Hz yourself never changes.",
                     "Khi dùng pin, màn hình tích hợp tạm về 60 Hz nếu đang để tần số cao, hiệu ứng làm mờ nhẹ hơn. Cắm sạc là trở lại như cũ. Nếu bạn tự chọn 60 Hz thì không bao giờ bị đổi.")
        SRow {
            title: Tr.t("Save power on battery", "Tiết kiệm điện khi dùng pin")
            MacSwitch {
                checked: SystemConf.get("power.battery_saver", "1") !== "0"
                onToggled: v => SystemConf.set("power.battery_saver", v ? "1" : "0")
            }
        }
    }
    SGroup {
        visible: SysInfo.conservation >= 0
        title: Tr.t("Battery Health", "Tình trạng pin")
        footer: Tr.t("Stops charging at about 80% to make the battery last longer. Requires your password.",
                     "Ngừng sạc ở khoảng 80% để pin bền hơn. Cần nhập mật khẩu.")
        SRow {
            title: Tr.t("Limit Charging to 80%", "Giới hạn sạc 80%")
            MacSwitch { checked: SysInfo.conservation === 1; onToggled: SysInfo.toggleConservation() }
        }
    }
}
