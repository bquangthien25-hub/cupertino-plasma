pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tuỳ chọn của shell, lưu ở ~/.config/cupertino-plasma/shell.json (System Settings ghi vào
// đây, mọi thành phần đọc và cập nhật ngay, không cần khởi động lại).
// Giá trị trống trong file = dùng mặc định, mặc định lấy từ biến môi trường
// (~/.config/cupertino-plasma/hyprland.env): CUPERTINO_LANG, CUPERTINO_WEATHER,
// CUPERTINO_DESKTOP_WIDGETS.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.config/cupertino-plasma"

    // ── Giá trị đã áp dụng mặc định ──
    readonly property string lang: data.lang !== "" ? data.lang : (Quickshell.env("CUPERTINO_LANG") || "auto")
    readonly property string weather: data.weather !== "" ? data.weather : (Quickshell.env("CUPERTINO_WEATHER") || "")
    readonly property bool desktopWidgets: data.desktopWidgets !== "" ? data.desktopWidgets === "on"
                                           : Quickshell.env("CUPERTINO_DESKTOP_WIDGETS") !== "0"
    readonly property bool dockMagnification: data.dockMagnification !== "off"
    readonly property bool banners: data.banners !== "off"
    readonly property bool showKdeApps: data.showKdeApps === "on"
    // Giao diện: light | dark | auto (auto = Sáng ban ngày 7:00–19:00, Tối ban đêm — như macOS)
    readonly property string appearance: ["light", "dark", "auto"].includes(data.appearance) ? data.appearance : "dark"
    property int hour: new Date().getHours()
    readonly property bool darkMode: appearance === "dark" || (appearance === "auto" && (hour < 7 || hour >= 19))
    Timer { interval: 60000; running: root.appearance === "auto"; repeat: true; onTriggered: root.hour = new Date().getHours() }
    // Đưa chế độ Sáng/Tối ra app (GTK, Qt, terminal, thanh tiêu đề…): scripts/cupertino-appearance.sh
    function applyAppearance() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts/cupertino-appearance.sh",
                                 root.darkMode ? "dark" : "light"]);
    }
    onDarkModeChanged: applyAppearance()
    Component.onCompleted: applyAppearance()

    // ── Ghi ──
    function set(key, value) { data[key] = value }

    Process { id: mkdir; command: ["mkdir", "-p", root.dir]; running: true }

    FileView {
        id: file
        path: root.dir + "/shell.json"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: data
            property string lang: ""               // "" | auto | vi | en
            property string weather: ""            // "" = theo IP · tên thành phố · "off"
            property string desktopWidgets: ""     // "" | on | off
            property string dockMagnification: ""  // "" | on | off
            property string banners: ""            // "" | on | off  (banner thông báo)
            property string showKdeApps: ""        // "" | on | off  (hiện app KDE trùng chức năng)
            property string appearance: ""         // "" (= dark) | light | dark | auto
        }
    }
}
