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
    readonly property bool lyrics: data.lyrics !== "off"
    readonly property string glassStyle: data.glassStyle || "liquid"
    readonly property bool desktopIcons: data.desktopIcons !== "off"   // tệp trong thư mục Desktop
    readonly property bool dockMagnification: data.dockMagnification !== "off"
    // Tải về trên Dock: icon thư mục (mặc định) hay Stack (chồng các tệp mới nhất)
    readonly property bool dockDownloadsStack: data.dockDownloadsStack === "on"
    readonly property bool dockPreviews: data.dockPreviews !== "off"
    // Tai thỏ kiểu MacBook giữa Menu Bar: off (mặc định) | static | live (nở ra khi phát nhạc)
    // Tự động ẩn thanh menu: never | fullscreen (mặc định, như macOS) | always
    readonly property string menuBarAutoHide: ["never", "always"].includes(data.menuBarAutoHide) ? data.menuBarAutoHide : "fullscreen"
    readonly property string notch: ["static", "live"].includes(data.notch) ? data.notch : "off"
    // Logo góc trái Menu Bar: apple (mặc định) | distro | macland | custom (ảnh menuLogoPath)
    readonly property string menuLogo: ["distro", "macland", "custom"].includes(data.menuLogo) ? data.menuLogo : "apple"
    readonly property string menuLogoPath: data.menuLogoPath
    readonly property bool startupSound: data.startupSound !== "off"   // tiếng khởi động khi đăng nhập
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

    // ── App ghim trên Dock ──
    // Mỗi mục: khoá có sẵn trong FloatingDock.pinnedSpec ("finder", "browser"…) hoặc "app:<desktop id>".
    readonly property var defaultDockPins: ["finder", "launchpad", "browser", "messages", "mail", "maps", "photos",
        "calendar", "contacts", "music", "notes", "office", "appstore", "terminal", "settings"]
    readonly property var dockPins: data.dockPins === "" ? defaultDockPins : data.dockPins.split("|").filter(s => s !== "" && s !== "-")
    function setDockPins(arr) { data.dockPins = arr.length === 0 ? "-" : arr.join("|") }
    function isDockPinned(key) { return dockPins.includes(key) }
    function pinToDock(key) { if (key && !dockPins.includes(key)) setDockPins(dockPins.concat([key])) }
    function unpinFromDock(key) { setDockPins(dockPins.filter(k => k !== key)) }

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
            property string desktopIcons: ""       // "" (= bật) | on | off
            property string glassStyle: ""         // "" (= liquid) | liquid | frosted
            property string lyrics: ""             // "" (= bật) | on | off — lời bài hát trong widget Đang phát (LRCLIB)
            property string dockMagnification: ""  // "" | on | off
            property string dockDownloadsStack: "" // "" (= thư mục) | on | off
            property string dockPreviews: ""       // "" (= bật) | on | off — xem trước cửa sổ khi rê chuột lên icon
            property string menuBarAutoHide: ""    // "" (= fullscreen) | never | fullscreen | always
            property string notch: ""              // "" (= off) | static | live
            property string startupSound: ""       // "" (= on) | on | off  (scripts/startup-sound.sh)
            property string banners: ""            // "" | on | off  (banner thông báo)
            property string showKdeApps: ""        // "" | on | off  (hiện app KDE trùng chức năng)
            property string appearance: ""         // "" (= dark) | light | dark | auto
            property string menuLogo: ""           // "" (= apple) | apple | distro | macland | custom
            property string menuLogoPath: ""       // ảnh tự chọn (png, svg, jpg…) khi menuLogo = custom
            property string dockPins: ""           // "" = mặc định · "a|b|app:x.desktop…" · "-" = trống
        }
    }
}
