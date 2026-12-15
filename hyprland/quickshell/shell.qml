//@ pragma IconTheme WhiteSur-dark

// macOS Shell cho Hyprland — entry point.
// Chạy: `quickshell` (tự động bởi hypr/conf/autostart.lua). Reload: lưu file là tự nạp lại.
// IPC:  quickshell ipc call <spotlight|clipboard|emoji|launchpad|missioncontrol|controlcenter|applemenu|notificationcenter> toggle
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services
import qs.settings

ShellRoot {
    // Hình nền động (video) — chỉ hiện khi đã chọn video làm hình nền
    Variants {
        model: Quickshell.screens
        LiveWallpaper {}
    }
    // Menu Bar + Dock trên mọi màn hình
    Variants {
        model: Quickshell.screens
        TopMenuBar {}
    }
    Variants {
        model: Quickshell.screens
        Notch {}          // tai thỏ (Cài đặt → Màn hình nền & Dock), mặc định tắt
    }
    Variants {
        model: Quickshell.screens
        FloatingDock {}
    }
    Variants {
        model: Quickshell.screens
        DesktopIcons {}   // tệp trong thư mục Desktop (Cài đặt → Màn hình nền & Dock); khai báo trước để widget nằm trên
    }
    Variants {
        model: Quickshell.screens
        DesktopWidgets {}
    }
    Variants {
        model: Quickshell.screens
        HotCorners {}     // góc nóng (Cài đặt → Màn hình nền & Dock)
    }

    // Overlay (chỉ hiện trên màn hình đang focus)
    SpotlightModal {}
    ClipboardPanel {}
    EmojiPicker {}
    Launchpad {}
    MissionControl {}
    NotificationPopup {}
    NotificationCenter {}
    OSD { id: osd }
    AppSwitcher {}
    GenieOverlay {}   // hiệu ứng Genie khi thu nhỏ / khôi phục cửa sổ (hypr/conf/windowfx.lua)
    // Hiệu ứng kiểu Compiz (Cài đặt → Màn hình nền & Dock → Hiệu ứng): cháy khi đóng, mở cửa sổ
    // kiểu lượn, chuyển Space bằng khối lập phương
    FxCube {}
    InstallDialog {}
    readonly property bool newAppsWatch: NewApps.ready   // theo dõi app mới cài ngay từ đầu (services/NewApps.qml)
    // System Settings: chỉ tạo cửa sổ khi mở (đóng = huỷ, không tốn bộ nhớ)
    LazyLoader {
        active: ShellState.settingsOpen
        SettingsWindow { visible: true }
    }
    LazyLoader {
        active: ShellState.clockOpen
        ClockApp { visible: true }
    }
    LazyLoader {
        active: ShellState.aboutOpen
        AboutWindow { visible: true }
    }
    LazyLoader {
        active: ShellState.maclandOpen
        MaclandApp { visible: true }
    }
    AlarmAlert {}     // báo thức / hẹn giờ reo
    DisplayConfirm {} // giữ / hoàn tác sau khi đổi độ phân giải, tần số quét

    IpcHandler {
        target: "spotlight"
        function toggle(): void { ShellState.toggleSpotlight() }
        function open(): void { ShellState.closeOverlays(); ShellState.spotlightOpen = true }
        function close(): void { ShellState.spotlightOpen = false }
        // spotlight search "<truy vấn>"  → mở Spotlight với truy vấn điền sẵn
        function search(q: string): void { ShellState.closeOverlays(); ShellState.spotlightPrefill = q; ShellState.spotlightOpen = true }
        // tên kết quả đang chọn ("" nếu không có), dùng cho kiểm thử
        function top(): string { return ShellState.spotlightOpen ? ShellState.spotlightTop : "" }
        // như bấm Enter
        function accept(): void { ShellState.spotlightAcceptRequested() }
    }
    IpcHandler {
        target: "clipboard"
        function toggle(): void { ShellState.toggleClipboard() }
    }
    IpcHandler {
        target: "emoji"
        function toggle(): void { ShellState.toggleEmoji() }
    }
    IpcHandler {
        target: "launchpad"
        function toggle(): void { ShellState.toggleLaunchpad() }
        // chế độ sửa (icon rung, ✕ để gỡ) — dùng cho kiểm thử
        function edit(): void { ShellState.closeOverlays(); ShellState.launchpadOpen = true; ShellState.launchpadEdit = true }
    }
    IpcHandler {
        target: "installer"
        // scripts/appimage.sh open <file> gọi khi mở file .AppImage chưa cài
        function appimage(path: string): void { ShellState.closeOverlays(); Installer.askAppImage(path) }
        // như bấm "Chuyển" / "Huỷ" trong hộp thoại (kiểm thử)
        function install(): void { Installer.installAppImage() }
        function cancel(): void { Installer.cancelAppImage() }
        // loại của app (flatpak | appimage | rpm | protected) — kiểm thử
        function kind(id: string): string { return Installer.kinds[id.replace(/\.desktop$/, "")] || (id.startsWith("appimage-") ? "appimage" : "") }
    }
    IpcHandler {
        target: "missioncontrol"
        function toggle(): void { ShellState.toggleMissionControl() }
    }
    IpcHandler {
        target: "controlcenter"
        function toggle(): void { ShellState.toggleControlCenter() }
    }
    IpcHandler {
        target: "applemenu"
        function toggle(): void { ShellState.toggleAppleMenu() }
    }
    IpcHandler {
        target: "settings"
        // settings open [wifi|bluetooth|battery|general|about|desktop|displays|wallpaper|notifications|sound|focus|lock|keyboard]
        function open(pane: string): void { ShellState.openSettings(pane) }
        function close(): void { ShellState.settingsOpen = false }
        // settings sheet wifi-details "<tên mạng>"  ·  settings sheet "" "" (đóng)
        function sheet(name: string, arg: string): void { if (name === "") ShellState.closeSheet(); else ShellState.openSheet(name, arg) }
        function sheetTab(tab: string): void { ShellState.settingsSheetTabRequested(tab) }
    }
    IpcHandler {
        target: "about"
        function open(): void { ShellState.aboutOpen = true }
        function close(): void { ShellState.aboutOpen = false }
    }
    IpcHandler {
        target: "macland"
        // macland open — app MacLand (phiên bản, cập nhật)
        function open(): void { ShellState.maclandOpen = true }
        function close(): void { ShellState.maclandOpen = false }
    }
    IpcHandler {
        target: "clock"
        // clock open [world|alarms|stopwatch|timers]
        function open(tab: string): void { ShellState.openClock(tab) }
        function close(): void { ShellState.clockOpen = false }
        function stop(): void { Clock.stopRing() }
        // clock timer <giây> — đặt hẹn giờ (kiểm thử)
        function timer(sec: int): void { Clock.addTimer(sec * 1000, "") }
    }
    IpcHandler {
        target: "widgets"
        function edit(): void { ShellState.widgetEdit = !ShellState.widgetEdit }
        function done(): void { ShellState.widgetEdit = false }
        // widgets add notes|reminders|photo|stocks|alarms|clock|calendar|weather|music|battery
        function add(type: string): void { ShellState.widgetAddRequested(type) }
    }
    IpcHandler {
        target: "notificationcenter"
        function toggle(): void { ShellState.toggleNotificationCenter() }
    }
    IpcHandler {
        target: "osd"
        // osd show volume|mic|brightness|kbd (để thử; phím cứng dùng sự kiện Hyprland)
        function show(kind: string): void { osd.show(kind) }
    }
    IpcHandler {
        target: "menubar"
        // menubar toggle wifi|bluetooth|battery|app|file|edit|view|go|window|help
        function toggle(name: string): void { ShellState.toggleStatusMenu(name) }
    }
    IpcHandler {
        target: "status"
        function refresh(): void { SysInfo.refresh() }
    }
}
