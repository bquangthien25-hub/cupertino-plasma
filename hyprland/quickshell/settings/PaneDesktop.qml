import QtQuick
import Quickshell.Io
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
        SRow {
            title: Tr.t("Show Downloads as Stack", "Hiện Tải về dạng chồng (Stack)")
            subtitle: Tr.t("Off: folder icon · On: the newest files stacked", "Tắt: icon thư mục · Bật: chồng các tệp mới nhất")
            MacSwitch { checked: Prefs.dockDownloadsStack; onToggled: v => Prefs.set("dockDownloadsStack", v ? "on" : "off") }
        }
        SRow {
            title: Tr.t("Show window previews", "Xem trước cửa sổ")
            subtitle: Tr.t("Point at a running app to see its windows", "Rê chuột lên app đang chạy để xem các cửa sổ của nó")
            MacSwitch { checked: Prefs.dockPreviews; onToggled: v => Prefs.set("dockPreviews", v ? "on" : "off") }
        }
    }
    SGroup {
        title: Tr.t("Menu Bar", "Thanh menu")
        footer: Tr.t("Live: the notch grows while music plays. Logo: click Custom… again to pick another picture (a square PNG or SVG works best).",
                     "Động: tai thỏ mở rộng khi đang phát nhạc. Logo: bấm Tự chọn… lần nữa để đổi ảnh khác (nên dùng PNG/SVG vuông).")
        SRow {
            title: Tr.t("Automatically hide and show the menu bar", "Tự động ẩn và hiện thanh menu")
            subtitle: Tr.t("Point at the top edge of the screen to show it", "Đưa chuột chạm mép trên màn hình để hiện")
            SSegmented {
                value: Prefs.menuBarAutoHide
                options: [{ value: "never", label: Tr.t("Never", "Không") },
                          { value: "fullscreen", label: Tr.t("In Full Screen", "Khi toàn màn hình") },
                          { value: "always", label: Tr.t("Always", "Luôn luôn") }]
                onPicked: v => Prefs.set("menuBarAutoHide", v)
            }
        }
        SRow {
            title: Tr.t("Notch", "Tai thỏ")
            SSegmented {
                value: Prefs.notch
                options: [{ value: "off", label: Tr.t("Off", "Tắt") }, { value: "static", label: Tr.t("Static", "Tĩnh") },
                          { value: "live", label: Tr.t("Live", "Động") }]
                onPicked: v => Prefs.set("notch", v)
            }
        }
        // Logo góc trái: Apple · distro · MacLand · ảnh tự chọn
        Item {
            width: parent.width
            height: 132
            Rectangle { x: 12; width: parent.width - 24; height: 1; color: Theme.fg(0.07) }
            Text {
                x: 12; y: 12
                textFormat: Text.PlainText
                text: Tr.t("Menu bar logo", "Logo trên thanh menu")
                color: Theme.text; font.family: Theme.font; font.pixelSize: 13
            }
            Row {
                x: 12; y: 40
                spacing: 12
                Repeater {
                    model: [{ kind: "apple", en: "Apple", vi: "Apple" },
                            { kind: "distro", en: Distro.name || "Distro", vi: Distro.name || "Distro" },
                            { kind: "macland", en: "MacLand", vi: "MacLand" },
                            { kind: "custom", en: "Custom…", vi: "Tự chọn…" }]
                    delegate: Column {
                        id: lt
                        required property var modelData
                        readonly property bool on: Prefs.menuLogo === modelData.kind
                        spacing: 5
                        Rectangle {
                            width: 86; height: 56; radius: 8
                            color: ltMa.containsMouse && !lt.on ? Theme.fg(0.10) : Theme.fg(0.06)
                            border.width: lt.on ? 2 : 1
                            border.color: lt.on ? Theme.accent : Theme.fg(0.12)
                            Rectangle {   // thanh menu thu nhỏ
                                x: 6; y: 6; width: parent.width - 12; height: 20; radius: 4
                                color: Theme.dark ? "#2c2c2e" : "#e5e5ea"
                                MenuLogo {
                                    x: 4; anchors.verticalCenter: parent.verticalCenter
                                    kind: lt.modelData.kind; size: 13
                                    visible: lt.modelData.kind !== "custom" || Prefs.menuLogoPath !== ""
                                }
                                Glyph {
                                    x: 5; anchors.verticalCenter: parent.verticalCenter
                                    visible: lt.modelData.kind === "custom" && Prefs.menuLogoPath === ""
                                    code: 0xF0415; size: 12; color: Theme.textDim
                                }
                                Row {
                                    x: 24; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                                    Repeater { model: 3; Rectangle { width: 12; height: 3; radius: 1.5; color: Theme.fg(0.3) } }
                                }
                            }
                            MouseArea {
                                id: ltMa
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (lt.modelData.kind === "custom" && (Prefs.menuLogoPath === "" || lt.on)) logoPicker.running = true;
                                    else Prefs.set("menuLogo", lt.modelData.kind);
                                }
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 86; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: Tr.t(lt.modelData.en, lt.modelData.vi)
                            color: lt.on ? Theme.text : Theme.textDim
                            font.family: Theme.font; font.pixelSize: 11; font.weight: lt.on ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
            Process {
                id: logoPicker
                command: ["zenity", "--file-selection", "--title=" + Tr.t("Choose a Logo", "Chọn logo"),
                          "--file-filter=" + Tr.t("Images", "Ảnh") + " | *.png *.svg *.jpg *.jpeg *.webp *.PNG *.SVG"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const v = text.trim();
                        if (v === "") return;
                        Prefs.set("menuLogoPath", v);
                        Prefs.set("menuLogo", "custom");
                    }
                }
            }
        }
    }
    // Hiệu ứng kiểu Compiz (hypr/conf/windowfx.lua + components/FxCube.qml), mặc định bật
    SGroup {
        title: Tr.t("Effects", "Hiệu ứng")
        SRow {
            title: Tr.t("Desktop cube", "Chuyển Space kiểu khối lập phương")
            subtitle: Tr.t("Off: Spaces slide and follow your fingers", "Tắt: Space trượt ngang, bám theo tay khi vuốt")
            MacSwitch { checked: SystemConf.getBool("fx.cube", true); onToggled: v => SystemConf.set("fx.cube", v ? 1 : 0) }
        }
        SRow {
            title: Tr.t("Alt+Tab style", "Kiểu Alt+Tab")
            SSegmented {
                value: SystemConf.get("switcher.style", "coverflow")
                options: [{ value: "coverflow", label: "Cover Flow" }, { value: "icons", label: Tr.t("Icons", "Icon") }]
                onPicked: v => SystemConf.set("switcher.style", v)
            }
        }
    }
    SGroup {
        title: Tr.t("Desktop & Stage Manager", "Màn hình nền")
        SRow {
            title: Tr.t("Show Widgets on Desktop", "Hiện widget trên màn hình nền")
            MacSwitch { checked: Prefs.desktopWidgets; onToggled: v => Prefs.set("desktopWidgets", v ? "on" : "off") }
        }
        SRow {
            title: Tr.t("Show Files on Desktop", "Hiện tệp trên màn hình nền")
            subtitle: Tr.t("Items in your Desktop folder", "Các mục trong thư mục Desktop")
            MacSwitch { checked: Prefs.desktopIcons; onToggled: v => Prefs.set("desktopIcons", v ? "on" : "off") }
        }
        SRow {
            title: Tr.t("Show Lyrics in Now Playing", "Hiện lời bài hát trong widget Đang phát")
            subtitle: Tr.t("Song title and artist are looked up on lrclib.net", "Tên bài và ca sĩ được tra trên lrclib.net")
            MacSwitch { checked: Prefs.lyrics; onToggled: v => Prefs.set("lyrics", v ? "on" : "off") }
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
        footer: Tr.t("Weather comes from Open-Meteo. Leave the city empty to use your approximate location (from your IP address, via ipinfo.io).",
                     "Dữ liệu thời tiết lấy từ Open-Meteo. Để trống thành phố thì dùng vị trí ước lượng theo địa chỉ IP (qua ipinfo.io).")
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
