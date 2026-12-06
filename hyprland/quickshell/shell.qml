//@ pragma IconTheme WhiteSur-dark

// macOS Shell cho Hyprland — entry point.
// Chạy: `quickshell` (tự động bởi hypr/conf/autostart.lua). Reload: lưu file là tự nạp lại.
// IPC:  quickshell ipc call <spotlight|launchpad|missioncontrol|controlcenter|applemenu> toggle
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

ShellRoot {
    // Menu Bar + Dock trên mọi màn hình
    Variants {
        model: Quickshell.screens
        TopMenuBar {}
    }
    Variants {
        model: Quickshell.screens
        FloatingDock {}
    }

    // Overlay (chỉ hiện trên màn hình đang focus)
    SpotlightModal {}
    Launchpad {}
    MissionControl {}
    NotificationPopup {}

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
        target: "launchpad"
        function toggle(): void { ShellState.toggleLaunchpad() }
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
        target: "status"
        function refresh(): void { SysInfo.refresh() }
    }
}
