import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs
import qs.services

// Hình nền động: phát video (lặp, tắt tiếng) ở layer Background, trên ảnh của hyprpaper.
// Đặt: System Settings → Hình nền → "Chọn video…" hoặc scripts/set-wallpaper.sh <video>.
// set-wallpaper.sh ghi "$wallpaper_video = <video>" vào wallpaper.conf, kèm khung hình đầu làm
// $wallpaper cho hyprpaper / màn hình khoá / Mission Control. Tạm dừng khi có cửa sổ toàn màn hình
// trên màn hình đó hoặc đang ở chế độ Tiết kiệm pin, để đỡ tốn CPU/GPU.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    property string video: ""
    visible: video !== ""

    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    mask: Region {}          // không nhận chuột
    WlrLayershell.namespace: "quickshell:livewallpaper"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    FileView {
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/wallpaper.conf"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const m = text().match(/^\$wallpaper_video\s*=\s*(.+)$/m);
            win.video = m ? m[1].trim() : "";
        }
        onLoadFailed: win.video = ""
    }

    readonly property var hmon: Hyprland.monitorFor(modelData)
    readonly property int wsId: hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : -1
    readonly property bool covered: Apps.clients.some(c => c.workspace && c.workspace.id === wsId && (c.fullscreen || 0) !== 0)
    readonly property bool saver: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property bool shouldPlay: visible && !covered && !saver

    Video {
        id: vid
        anchors.fill: parent
        source: win.video !== "" ? "file://" + win.video : ""
        loops: MediaPlayer.Infinite
        muted: true
        fillMode: VideoOutput.PreserveAspectCrop
        onSourceChanged: if (win.shouldPlay) play()
        Component.onCompleted: if (win.shouldPlay) play()
    }
    onShouldPlayChanged: shouldPlay ? vid.play() : vid.pause()
}
