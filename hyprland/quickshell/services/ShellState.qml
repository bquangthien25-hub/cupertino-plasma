pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Trạng thái dùng chung giữa các thành phần (overlay nào đang mở…).
Singleton {
    id: root
    property bool spotlightOpen: false
    // Spotlight điều khiển từ IPC (script / kiểm thử): điền sẵn truy vấn, chạy kết quả đầu
    property string spotlightPrefill: ""
    property string spotlightTop: ""       // tên kết quả đang chọn (để kiểm thử qua IPC)
    signal spotlightAcceptRequested()
    property bool launchpadOpen: false
    property bool missionControlOpen: false
    property bool notificationCenterOpen: false

    // Màn hình đang focus (overlay chỉ hiện ở đây)
    readonly property var focusedScreen: {
        const m = Hyprland.focusedMonitor;
        const scr = Quickshell.screens;
        if (m) for (let i = 0; i < scr.length; i++) if (scr[i].name === m.name) return scr[i];
        return scr.length > 0 ? scr[0] : null;
    }

    // Menu Bar trên màn hình đang focus lắng nghe các tín hiệu này
    signal toggleControlCenter()
    signal toggleAppleMenu()

    function closeOverlays() { spotlightOpen = false; launchpadOpen = false; missionControlOpen = false; notificationCenterOpen = false }
    function toggleNotificationCenter() { const v = !notificationCenterOpen; closeOverlays(); notificationCenterOpen = v }
    function toggleSpotlight() { const v = !spotlightOpen; closeOverlays(); spotlightOpen = v }
    function toggleLaunchpad() { const v = !launchpadOpen; closeOverlays(); launchpadOpen = v }
    function toggleMissionControl() { const v = !missionControlOpen; closeOverlays(); missionControlOpen = v }
}
