pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Trạng thái dùng chung giữa các thành phần (overlay nào đang mở…).
Singleton {
    id: root
    property bool spotlightOpen: false
    property bool clipboardOpen: false     // lịch sử clipboard (Super+V)
    property bool emojiOpen: false         // bảng Emoji (Super+.)

    // ── Quay màn hình (scripts/screen-record.sh): nút ■ + thời gian trên Menu Bar ──
    // Script báo qua IPC: quickshell ipc call recording set <0|1> <giây bắt đầu>. Quickshell khởi động
    // lại giữa lúc đang quay (crash…) thì hỏi lại trạng thái một lần.
    property bool recording: false
    property real recordingSince: 0
    IpcHandler {
        target: "recording"
        function set(on: string, since: string): void {
            root.recording = on === "1";
            root.recordingSince = Number(since) || Date.now() / 1000;
        }
    }
    Process {
        running: true
        command: [Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts/screen-record.sh", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.trim().match(/^recording (\d+)/);
                if (m) { root.recording = true; root.recordingSince = Number(m[1]); }
            }
        }
    }
    // Spotlight điều khiển từ IPC (script / kiểm thử): điền sẵn truy vấn, chạy kết quả đầu
    property string spotlightPrefill: ""
    property string spotlightTop: ""       // tên kết quả đang chọn (để kiểm thử qua IPC)
    signal spotlightAcceptRequested()
    property bool launchpadOpen: false
    property bool launchpadEdit: false       // Launchpad: icon rung, ✕ để gỡ app
    property bool missionControlOpen: false
    property bool notificationCenterOpen: false

    // System Settings: mở một mục (wifi, bluetooth, battery, sound, displays…)
    property bool settingsOpen: false
    property bool maclandOpen: false         // app MacLand (cập nhật, components/MaclandApp.qml)
    property bool aboutOpen: false           // "About This Computer" (components/AboutWindow.qml)
    property bool clockOpen: false           // app Đồng hồ (components/ClockApp.qml)
    property string clockTab: "world"        // world | alarms | stopwatch | timers
    property bool widgetEdit: false          // chế độ sửa widget màn hình nền
    signal widgetAddRequested(string type)
    function openClock(tab) { if (tab) clockTab = tab; clockOpen = true }
    // Dock → ô của từng cửa sổ thu nhỏ (address → [x, y, w, h], toạ độ toàn cục) cho hiệu ứng khôi phục
    property var dockMinRects: ({})
    property string settingsPane: "wifi"
    property string settingsWifiTarget: ""   // SSID cần nhập mật khẩu (từ menu Wi-Fi)
    // Bảng phụ (sheet) phủ lên cửa sổ Settings, vd. "wifi-details" với arg = tên mạng
    property string settingsSheet: ""
    property string settingsSheetArg: ""
    property bool storageDirty: false        // StorageSheet đã xoá tệp → Dung lượng tính lại khi đóng
    function openSheet(name, arg) { settingsSheetArg = arg || ""; settingsSheet = name }
    function closeSheet() { settingsSheet = ""; settingsSheetArg = "" }
    signal settingsSheetTabRequested(string tab)   // chuyển tab trong sheet (IPC, kiểm thử)
    function openSettings(pane) {
        closeOverlays();
        if (pane) settingsPane = pane;
        // Đã mở (bị cửa sổ khác che, ở Space khác hay đã thu nhỏ) → đưa lên trước, như macOS
        if (settingsOpen) {
            const w = Apps.clients.find(c => c.class === "org.quickshell" || c.initialClass === "org.quickshell");
            if (w) Apps.activate([w]);
        }
        settingsOpen = true;
    }

    // Màn hình đang focus (overlay chỉ hiện ở đây)
    readonly property var focusedScreen: {
        const m = Hyprland.focusedMonitor;
        const scr = Quickshell.screens;
        if (m) for (let i = 0; i < scr.length; i++) if (scr[i].name === m.name) return scr[i];
        return scr.length > 0 ? scr[0] : null;
    }

    // Menu Bar trên màn hình đang focus lắng nghe các tín hiệu này
    // Menu Bar đang tự ẩn trên màn hình nào (TopMenuBar ghi; tai thỏ ẩn theo)
    property var barHidden: ({})
    function setBarHidden(name, hidden) {
        if (!name || !!barHidden[name] === hidden) return;
        const m = Object.assign({}, barHidden); m[name] = hidden; barHidden = m;
    }
    property int notchWidth: 0               // bề rộng tai thỏ đang hiện (Notch ghi, TopMenuBar chừa chỗ)
    property var dockPinnedIds: ({})        // desktop id → khoá ghim trên Dock (FloatingDock ghi)
    signal toggleControlCenter()
    signal toggleAppleMenu()
    signal toggleStatusMenu(string name)   // "wifi" | "bluetooth" | "battery" (IPC menubar)

    function closeOverlays() { spotlightOpen = false; clipboardOpen = false; emojiOpen = false; launchpadOpen = false; missionControlOpen = false; notificationCenterOpen = false }
    function toggleNotificationCenter() { const v = !notificationCenterOpen; closeOverlays(); notificationCenterOpen = v }
    function toggleClipboard() { const v = !clipboardOpen; closeOverlays(); clipboardOpen = v }
    function toggleEmoji() { const v = !emojiOpen; closeOverlays(); emojiOpen = v }
    function toggleSpotlight() { const v = !spotlightOpen; closeOverlays(); spotlightOpen = v }
    function toggleLaunchpad() { const v = !launchpadOpen; closeOverlays(); launchpadOpen = v }
    function toggleMissionControl() { const v = !missionControlOpen; closeOverlays(); missionControlOpen = v }
}
