pragma Singleton
import QtQuick
import Quickshell

// Bảng màu / kích thước chuẩn macOS Sequoia (Dark, Frosted Glass).
// Nền bán trong suốt + blur của Hyprland (layer rule "quickshell.*") = kính mờ.
Singleton {
    id: theme

    // ── Font ──
    readonly property string font: "Inter"                    // thay "SF Pro Display" nếu đã cài
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "JetBrainsMono Nerd Font"  // glyph Nerd Font cho status icon
    readonly property int fontSize: 13

    // ── Màu ──
    readonly property color text: "#f5f5f7"
    readonly property color textDim: Qt.rgba(1, 1, 1, 0.55)
    readonly property color textFaint: Qt.rgba(1, 1, 1, 0.35)
    readonly property color accent: "#0a84ff"                 // systemBlue (dark)
    readonly property color green: "#30d158"
    readonly property color red: "#ff453a"
    readonly property color orange: "#ff9f0a"
    readonly property color yellow: "#ffd60a"

    readonly property color barBg: Qt.rgba(0.11, 0.11, 0.12, 0.45)
    readonly property color glass: Qt.rgba(0.14, 0.14, 0.16, 0.62)      // panel lớn (Dock, CC, Spotlight)
    readonly property color glassStrong: Qt.rgba(0.12, 0.12, 0.14, 0.82)  // menu thả xuống
    readonly property color tile: Qt.rgba(1, 1, 1, 0.08)                 // thẻ trong Control Center
    readonly property color tileHover: Qt.rgba(1, 1, 1, 0.14)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.12)
    readonly property color border: Qt.rgba(1, 1, 1, 0.18)               // viền sáng mảnh 1px
    readonly property color separator: Qt.rgba(1, 1, 1, 0.22)
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.35)

    // ── Kích thước ──
    readonly property int barHeight: 28
    readonly property int radiusTile: 14
    readonly property int radiusPanel: 18
    readonly property int radiusMenu: 10
    readonly property int dockIcon: 50
    readonly property int dockIconMax: 80
    readonly property int dockMargin: 6

    // ── Chuyển động (gần với bezier macos 0.22,1,0.36,1 của Hyprland) ──
    readonly property int animFast: 140
    readonly property int animNormal: 240
    readonly property var curve: [0.22, 1, 0.36, 1, 1, 1]
}
