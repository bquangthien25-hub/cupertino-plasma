import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// Góc nóng (Hot Corners) như macOS: đưa chuột chạm góc màn hình → làm một việc.
// Chọn việc cho từng góc ở System Settings → Màn hình nền & Dock (khoá hotcorner.<tl|tr|bl|br>).
// Mỗi góc là một lớp phủ 2×2 điểm ảnh vô hình; chỉ tạo khi góc đó có việc.
Scope {
    id: root
    required property var modelData            // màn hình

    // Mặc định: dưới-trái Mission Control, dưới-phải Hiện màn hình nền
    readonly property var defaults: ({ tl: "none", tr: "none", bl: "mission_control", br: "desktop" })
    function actionOf(c) { return SystemConf.get("hotcorner." + c, defaults[c]) }

    function run(a) {
        switch (a) {
        case "mission_control": ShellState.toggleMissionControl(); break;
        case "hidden_windows":  Apps.dispatch(`hl.dsp.workspace.toggle_special("minimized")`); break;
        case "desktop":         Quickshell.execDetached(["hyprctl", "eval", "cupertino_show_desktop()"]); break;
        case "launchpad":       ShellState.toggleLaunchpad(); break;
        case "spotlight":       ShellState.toggleSpotlight(); break;
        case "notifications":   ShellState.toggleNotificationCenter(); break;
        case "control_center":  ShellState.toggleControlCenter(); break;
        case "lock":            Quickshell.execDetached(["sh", "-c", "pidof hyprlock || hyprlock"]); break;
        }
    }

    Variants {
        model: ["tl", "tr", "bl", "br"]
        PanelWindow {
            id: corner
            required property string modelData
            readonly property string action: root.actionOf(modelData)
            screen: root.modelData
            visible: action !== "none"
            anchors {
                top: corner.modelData[0] === "t"; bottom: corner.modelData[0] === "b"
                left: corner.modelData[1] === "l"; right: corner.modelData[1] === "r"
            }
            implicitWidth: 2
            implicitHeight: 2
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:hotcorner"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                // dừng ở góc một chút mới chạy (lướt chuột qua không kích hoạt nhầm)
                onContainsMouseChanged: containsMouse ? dwell.restart() : dwell.stop()
            }
            Timer { id: dwell; interval: 120; onTriggered: root.run(corner.action) }
        }
    }
}
