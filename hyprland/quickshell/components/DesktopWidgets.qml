import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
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

    // Bấm widget = mở app tương ứng (như macOS). App chưa cài thì mở trang Cài đặt gần nhất.
    function openApp(ids, pane) {
        menu.visible = false;
        for (const id of ids) {
            const e = DesktopEntries.byId(id);
            if (e) { Apps.open(e); return; }
        }
        if (pane) ShellState.openSettings(pane);
    }
    function showMenu(card, x, y) {
        const p = card.mapToItem(grid, x, y);
        menu.at = Qt.point(p.x, p.y);
        menu.visible = true;
    }

    Column {
        id: grid
        spacing: 16
        Row {
            spacing: 16
            ClockWidget {
                id: wClock
                onClicked: win.openApp(["org.gnome.clocks"], "general")
                onContextRequested: (x, y) => win.showMenu(wClock, x, y)
            }
            CalendarWidget {
                id: wCal
                onClicked: win.openApp(["org.gnome.Calendar"], "general")
                onContextRequested: (x, y) => win.showMenu(wCal, x, y)
            }
        }
        NowPlayingWidget {
            id: wMusic
            onContextRequested: (x, y) => win.showMenu(wMusic, x, y)
        }
        WeatherWidget {
            id: wWeather
            size: "medium"
            onClicked: win.openApp(["org.gnome.Weather"], "desktop")
            onContextRequested: (x, y) => win.showMenu(wWeather, x, y)
        }
        BatteryWidget {
            id: wBat
            onClicked: { menu.visible = false; ShellState.openSettings("battery") }
            onContextRequested: (x, y) => win.showMenu(wBat, x, y)
        }
    }

    // Menu chuột phải của widget (như "Sửa widget…" trên macOS)
    PopupWindow {
        id: menu
        property point at: Qt.point(0, 0)
        visible: false
        color: "transparent"
        anchor.window: win
        anchor.rect.x: at.x
        anchor.rect.y: at.y
        anchor.gravity: Edges.Bottom | Edges.Right
        implicitWidth: 220
        implicitHeight: mcol.implicitHeight + 10
        DeferredGrab { want: menu.visible; windows: [menu, win]; onCleared: menu.visible = false }
        // mở Launchpad / Mission Control / Spotlight / Cài đặt thì đóng menu
        Connections {
            target: ShellState
            function onLaunchpadOpenChanged() { menu.visible = false }
            function onMissionControlOpenChanged() { menu.visible = false }
            function onSpotlightOpenChanged() { menu.visible = false }
            function onSettingsOpenChanged() { menu.visible = false }
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            LiquidGlass { radius: parent.radius }
            border.width: 1
            border.color: Theme.border
            Column {
                id: mcol
                y: 5
                width: parent.width
                MenuItem { text: Tr.t("Edit Widgets…", "Sửa widget…"); onTriggered: { menu.visible = false; ShellState.openSettings("desktop") } }
                MenuItem { separator: true }
                MenuItem { text: Tr.t("Hide Widgets", "Ẩn widget"); onTriggered: { menu.visible = false; Prefs.set("desktopWidgets", "off") } }
            }
        }
    }
}
