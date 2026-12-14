pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Bảng màu / kích thước chuẩn macOS (Sáng & Tối, Frosted Glass).
// Nền bán trong suốt + blur của Hyprland (layer rule "quickshell.*") = kính mờ.
Singleton {
    id: theme

    // ── Font ──
    readonly property string font: "Inter"                    // thay "SF Pro Display" nếu đã cài
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    // Bản "Propo": độ rộng mỗi icon = đúng nét vẽ. Bản thường để icon tràn sang phải ô chữ
    // (ô 8.4 px, nét 11–13 px) nên icon trong ô màu, nút tròn… bị lệch phải tới ~4 px.
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"
    readonly property int fontSize: 13

    // ── Chế độ Sáng / Tối (Cài đặt hệ thống → Giao diện) ──
    readonly property bool dark: Prefs.darkMode
    // Kiểu kính: Liquid Glass (mặc định, trong hơn + viền sáng, components/LiquidGlass.qml) hoặc Mờ (cũ)
    readonly property bool liquid: Prefs.glassStyle !== "frosted"
    // Lớp phủ trung tính: trắng trên nền tối, đen (nhạt hơn) trên nền sáng — như macOS.
    function fg(a) { return dark ? Qt.rgba(1, 1, 1, a) : Qt.rgba(0, 0, 0, Math.min(1, a * 0.65)) }

    // ── Màu ──
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textDim: dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.55)
    readonly property color textFaint: dark ? Qt.rgba(1, 1, 1, 0.35) : Qt.rgba(0, 0, 0, 0.3)
    readonly property color accent: dark ? "#0a84ff" : "#007aff"        // systemBlue
    readonly property color green: dark ? "#30d158" : "#34c759"
    readonly property color red: dark ? "#ff453a" : "#ff3b30"
    readonly property color orange: dark ? "#ff9f0a" : "#ff9500"
    readonly property color yellow: dark ? "#ffd60a" : "#ffcc00"

    readonly property color barBg: dark ? Qt.rgba(0.11, 0.11, 0.12, 0.45) : Qt.rgba(0.97, 0.97, 0.98, 0.5)
    readonly property color glass: liquid ? (dark ? Qt.rgba(0.13, 0.13, 0.15, 0.42) : Qt.rgba(0.97, 0.97, 0.99, 0.5))
                                          : (dark ? Qt.rgba(0.14, 0.14, 0.16, 0.62) : Qt.rgba(0.96, 0.96, 0.98, 0.68))        // panel lớn (Dock, CC, Spotlight)
    readonly property color glassStrong: liquid ? (dark ? Qt.rgba(0.12, 0.12, 0.14, 0.7) : Qt.rgba(0.96, 0.96, 0.98, 0.78))
                                                : (dark ? Qt.rgba(0.12, 0.12, 0.14, 0.82) : Qt.rgba(0.95, 0.95, 0.97, 0.88))  // menu thả xuống
    readonly property color tile: fg(0.08)               // thẻ trong Control Center
    readonly property color tileHover: fg(0.14)
    readonly property color hover: fg(0.12)
    readonly property color border: dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.12)   // viền mảnh 1px
    readonly property color separator: dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color shadow: dark ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.2)
    readonly property color scrim: dark ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.2)     // nền mờ sau hộp thoại

    // Cửa sổ (Cài đặt hệ thống, hộp thoại)
    readonly property color windowBg: dark ? "#1e1e20" : "#ececec"
    readonly property color sidebarBg: dark ? Qt.rgba(0.17, 0.17, 0.18, 0.92) : Qt.rgba(0.91, 0.91, 0.92, 0.94)
    readonly property color sheetBg: dark ? "#28282a" : "#f2f2f2"
    readonly property color alertBg: dark ? "#323234" : "#f6f6f6"
    readonly property color controlBg: dark ? "#2c2c2e" : "#ffffff"     // ô ảnh, ô biểu tượng
    readonly property color groupBg: dark ? Qt.rgba(1, 1, 1, 0.055) : Qt.rgba(1, 1, 1, 0.75)  // nhóm trong Cài đặt
    readonly property color groupBorder: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.07)
    readonly property color hairline: dark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0, 0, 0, 0.1)  // đường chia khung

    // ── Kích thước ──
    // Có tai thỏ: Menu Bar cao hơn như MacBook có tai thỏ (components/Notch.qml)
    readonly property int barHeight: Prefs.notch !== "off" ? 32 : 28
    readonly property int notchWidth: 190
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
