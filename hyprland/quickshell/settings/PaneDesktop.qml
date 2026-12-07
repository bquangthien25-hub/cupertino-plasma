import QtQuick
import qs
import qs.components
import qs.services

// System Settings → Màn hình nền & Dock
Column {
    id: root
    spacing: 22
    SGroup {
        title: "Dock"
        SRow {
            title: Tr.t("Magnification", "Phóng to")
            subtitle: Tr.t("Enlarge icons under the pointer", "Phóng to icon dưới con trỏ")
            MacSwitch { checked: Prefs.dockMagnification; onToggled: v => Prefs.set("dockMagnification", v ? "on" : "off") }
        }
        SRow {
            title: Tr.t("Automatically hide and show the Dock", "Tự động ẩn và hiện Dock")
            subtitle: Tr.t("Hides when a window touches it", "Ẩn khi có cửa sổ chạm vào")
            MacSwitch { checked: true; enabled: false }
        }
    }
    SGroup {
        title: Tr.t("Desktop & Stage Manager", "Màn hình nền")
        SRow {
            title: Tr.t("Show Widgets on Desktop", "Hiện widget trên màn hình nền")
            MacSwitch { checked: Prefs.desktopWidgets; onToggled: v => Prefs.set("desktopWidgets", v ? "on" : "off") }
        }
    }
    SGroup {
        title: Tr.t("Launchpad & Spotlight", "Launchpad & Spotlight")
        footer: Tr.t("KDE Plasma's own system tools are always hidden here. This only adds KDE apps that duplicate an app you already have (Dolphin, Konsole, Okular…).",
                     "Công cụ hệ thống của KDE Plasma luôn được ẩn ở đây. Tuỳ chọn này chỉ hiện thêm các app KDE trùng chức năng với app đã có (Dolphin, Konsole, Okular…).")
        SRow {
            title: Tr.t("Show KDE Plasma apps", "Hiện app của KDE Plasma")
            MacSwitch { checked: Prefs.showKdeApps; onToggled: v => Prefs.set("showKdeApps", v ? "on" : "off") }
        }
    }
    SGroup {
        title: Tr.t("Weather", "Thời tiết")
        footer: Tr.t("Weather comes from wttr.in. Leave the city empty to use your approximate location (from your IP address).",
                     "Dữ liệu thời tiết lấy từ wttr.in. Để trống thành phố thì dùng vị trí ước lượng theo địa chỉ IP.")
        SRow {
            title: Tr.t("Show Weather", "Hiện thời tiết")
            MacSwitch { checked: Weather.enabled; onToggled: v => Prefs.set("weather", v ? (city.text || "") : "off") }
        }
        SRow {
            visible: Weather.enabled
            title: Tr.t("City", "Thành phố")
            STextField {
                id: city
                implicitWidth: 200
                placeholder: Weather.city || Tr.t("Automatic", "Tự động")
                text: Prefs.weather.toLowerCase() === "off" ? "" : Prefs.weather
                onAccepted: t => { if (t.trim() !== Prefs.weather) Prefs.set("weather", t.trim()) }
            }
        }
    }
    SGroup {
        title: "Mission Control"
        SRow { title: "Mission Control"; Text { textFormat: Text.PlainText; text: "Super+Tab · " + Tr.t("3-finger swipe up", "vuốt 3 ngón lên"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 } }
        SRow { title: Tr.t("Application windows", "Cửa sổ ứng dụng"); Text { textFormat: Text.PlainText; text: "Ctrl+Alt+↓ · " + Tr.t("3-finger swipe down", "vuốt 3 ngón xuống"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 } }
        SRow { title: Tr.t("Switch Spaces", "Chuyển Space"); Text { textFormat: Text.PlainText; text: "Ctrl+Alt+← → · " + Tr.t("3-finger swipe", "vuốt 3 ngón"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 } }
    }

    // ── Góc nóng (components/HotCorners.qml) ──
    readonly property var cornerDefaults: ({ tl: "none", tr: "none", bl: "mission_control", br: "desktop" })
    readonly property var cornerActions: [
        { value: "none", label: "—" },
        { value: "mission_control", label: "Mission Control" },
        { value: "hidden_windows", label: Tr.t("Application Windows", "Cửa sổ đã ẩn") },
        { value: "desktop", label: Tr.t("Desktop", "Màn hình nền") },
        { value: "notifications", label: Tr.t("Notification Center", "Trung tâm thông báo") },
        { value: "control_center", label: Tr.t("Control Center", "Trung tâm điều khiển") },
        { value: "launchpad", label: "Launchpad" },
        { value: "spotlight", label: "Spotlight" },
        { value: "lock", label: Tr.t("Lock Screen", "Khoá màn hình") }
    ]
    SGroup {
        title: Tr.t("Hot Corners", "Góc nóng")
        footer: Tr.t("Move the pointer into a screen corner to start an action.",
                     "Đưa con trỏ chạm góc màn hình để làm một việc.")
        Repeater {
            model: [
                { c: "tl", name: Tr.t("Top left", "Góc trên trái") },
                { c: "tr", name: Tr.t("Top right", "Góc trên phải") },
                { c: "bl", name: Tr.t("Bottom left", "Góc dưới trái") },
                { c: "br", name: Tr.t("Bottom right", "Góc dưới phải") }
            ]
            SRow {
                required property var modelData
                title: modelData.name
                SSelect {
                    implicitWidth: 220
                    options: root.cornerActions
                    value: SystemConf.get("hotcorner." + modelData.c, root.cornerDefaults[modelData.c])
                    onPicked: v => {
                        const k = "hotcorner." + modelData.c;
                        if (v === root.cornerDefaults[modelData.c]) SystemConf.unset(k); else SystemConf.set(k, v);
                    }
                }
            }
        }
    }
}
