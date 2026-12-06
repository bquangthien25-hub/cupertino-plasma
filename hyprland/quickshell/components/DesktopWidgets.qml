import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// Widget trên desktop kiểu macOS Sonoma: nằm trên hình nền, dưới mọi cửa sổ (layer Bottom).
// Tắt: System Settings → Desktop & Dock (hoặc CUPERTINO_DESKTOP_WIDGETS=0).
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    // Chỉ ở màn hình chính (màn hình đầu tiên)
    visible: Prefs.desktopWidgets && Quickshell.screens.length > 0
             && Quickshell.screens[0].name === modelData.name

    anchors { top: true; left: true }
    margins { top: Theme.barHeight + 18; left: 22 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "quickshell:desktopwidgets"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Column {
        id: grid
        spacing: 16
        Row {
            spacing: 16
            ClockWidget {}
            CalendarWidget {}
        }
        WeatherWidget { size: "medium" }
        BatteryWidget {}
    }
}
