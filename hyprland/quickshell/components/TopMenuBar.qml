import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs
import qs.services

// Menu Bar macOS (28px): Apple ▸ tên app in đậm  …  GPU · VPN · bộ gõ · Wi-Fi · BT · Pin · CC · Đồng hồ
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: Theme.barBg
    WlrLayershell.namespace: "quickshell:bar"
    WlrLayershell.layer: WlrLayer.Top

    // Tên ứng dụng đang focus
    readonly property var activeTop: ToplevelManager.activeToplevel
    readonly property string appName: {
        const t = activeTop;
        if (!t || !t.appId) return "Finder";
        return Apps.nameFor(t.appId);
    }

    Connections {
        target: ShellState
        function onToggleControlCenter() { if (bar.screen === ShellState.focusedScreen) cc.open = !cc.open }
        function onToggleAppleMenu() { if (bar.screen === ShellState.focusedScreen) appleMenu.open = !appleMenu.open }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    // "T6 6 Th12  11:14" (vi) · "Fri 6 Dec  11:14" (en)
    function barDate(d) {
        if (!Tr.vi) return Qt.locale("en_GB").toString(d, "ddd d MMM") + "  " + Qt.formatTime(d, "HH:mm");
        const days = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
        return days[d.getDay()] + " " + d.getDate() + " Th" + (d.getMonth() + 1) + "  " + Qt.formatTime(d, "HH:mm");
    }

    // ── Trái ──
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        BarButton {
            id: appleBtn
            padding: 10
            active: appleMenu.open
            onClicked: appleMenu.open = !appleMenu.open
            Glyph { code: 0xF179; size: 16; anchors.verticalCenter: parent.verticalCenter }
        }
        BarButton {
            padding: 9
            onClicked: ShellState.toggleMissionControl()
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: bar.appName
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.Bold
            }
        }
        // Spaces (workspace) — chấm nhỏ, giống chỉ báo Stage/Spaces
        Row {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 8
            spacing: 5
            Repeater {
                model: Hyprland.workspaces.values.filter(w => w.id > 0 && (!w.monitor || w.monitor.name === bar.screen.name))
                delegate: Rectangle {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: modelData.active ? 16 : 6
                    height: 6
                    radius: 3
                    color: modelData.active ? Theme.text : Theme.textFaint
                    Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: Apps.dispatch(`hl.dsp.focus({ workspace = ${parent.modelData.id} })`) }
                }
            }
        }
    }

    // ── Phải ──
    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        // GPU rời: xanh = D3cold/OFF, đỏ = đang bật ngầm
        BarButton {
            visible: SysInfo.gpu !== "none"
            onClicked: Quickshell.execDetached(["kitty", "--hold", SysInfo.scripts + "/gpu-status.sh", "-v"])
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                code: 0xF035B
                size: 15
                color: SysInfo.gpu === "on" ? Theme.red : SysInfo.gpu === "idle" ? Theme.orange : Theme.green
                property bool blink: false
                opacity: SysInfo.gpu === "on" && blink ? 0.35 : 1
                Behavior on opacity { NumberAnimation { duration: 600 } }
                Timer { running: SysInfo.gpu === "on"; interval: 700; repeat: true; onTriggered: parent.blink = !parent.blink }
            }
        }
        // IP VPN lab (chỉ hiện khi có tun0/wg0…)
        BarButton {
            visible: SysInfo.vpnIp !== ""
            onClicked: Quickshell.execDetached(["wl-copy", SysInfo.vpnIp])
            Glyph { anchors.verticalCenter: parent.verticalCenter; code: 0xF0582; size: 14; color: Theme.green }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: SysInfo.vpnIp
                color: Theme.text
                font.family: Theme.fontMono
                font.pixelSize: 12
            }
        }
        // Bộ gõ: V / E (bấm để chuyển)
        BarButton {
            onClicked: SysInfo.toggleIme()
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 16; radius: 4
                color: SysInfo.ime === "V" ? Theme.text : "transparent"
                border.width: 1.2
                border.color: Theme.text
                Text {
                    anchors.centerIn: parent
                    text: SysInfo.ime
                    color: SysInfo.ime === "V" ? "#1c1c1e" : Theme.text
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }
        // Wi-Fi
        BarButton {
            onClicked: cc.open = !cc.open
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                code: SysInfo.ethernet && !SysInfo.ssid ? 0xF0200
                    : !SysInfo.wifiOn ? 0xF092D
                    : !SysInfo.ssid ? 0xF092F
                    : SysInfo.wifiSignal > 75 ? 0xF0928 : SysInfo.wifiSignal > 50 ? 0xF0925 : SysInfo.wifiSignal > 25 ? 0xF0922 : 0xF091F
                color: SysInfo.wifiOn || SysInfo.ethernet ? Theme.text : Theme.textFaint
            }
        }
        // Bluetooth
        BarButton {
            id: btBtn
            readonly property var adapter: Bluetooth.defaultAdapter
            visible: adapter !== null
            onClicked: cc.open = !cc.open
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                readonly property bool connected: btBtn.adapter && btBtn.adapter.devices.values.some(d => d.connected)
                code: !btBtn.adapter || !btBtn.adapter.enabled ? 0xF00B2 : connected ? 0xF00B1 : 0xF00AF
                color: btBtn.adapter && btBtn.adapter.enabled ? Theme.text : Theme.textFaint
            }
        }
        // Pin: % + công suất thực (W)
        BarButton {
            id: batBtn
            readonly property var bat: UPower.displayDevice
            readonly property real pct: bat ? (bat.percentage > 1 ? bat.percentage / 100 : bat.percentage) : 0
            readonly property bool charging: bat && (bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged || bat.state === UPowerDeviceState.PendingCharge)
            visible: bat !== null && bat.isLaptopBattery
            onClicked: cc.open = !cc.open
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(batBtn.pct * 100) + "%"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 12
            }
            BatteryIcon {
                anchors.verticalCenter: parent.verticalCenter
                level: batBtn.pct
                charging: batBtn.charging
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: batBtn.bat && Math.abs(batBtn.bat.changeRate) > 0.05
                text: batBtn.bat ? Math.abs(batBtn.bat.changeRate).toFixed(1) + "W" : ""
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: 11
            }
        }
        // Control Center (biểu tượng 2 công tắc)
        BarButton {
            id: ccBtn
            active: cc.open
            onClicked: cc.open = !cc.open
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        width: 15; height: 6; radius: 3
                        color: "transparent"
                        border.width: 1.2
                        border.color: Theme.text
                        Rectangle {
                            width: 4; height: 4; radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: index === 0 ? parent.width - width - 1 : 1
                            color: Theme.text
                        }
                    }
                }
            }
        }
        // Spotlight
        BarButton {
            onClicked: ShellState.toggleSpotlight()
            Glyph { anchors.verticalCenter: parent.verticalCenter; code: 0xF002; size: 13 }
        }
        // Đồng hồ: bấm để mở Notification Center (như macOS). Mặt trăng = đang bật Tập trung.
        BarButton {
            active: ShellState.notificationCenterOpen
            onClicked: ShellState.toggleNotificationCenter()
            Glyph { visible: Notifs.dnd; anchors.verticalCenter: parent.verticalCenter; code: 0xF0594; size: 13; rightPadding: 6 }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: bar.barDate(clock.date)
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.Medium
            }
        }
    }

    // ── Apple menu ──
    PopupWindow {
        id: appleMenu
        property bool open: false
        visible: open
        color: "transparent"
        anchor.window: bar
        anchor.item: appleBtn
        anchor.edges: Edges.Bottom | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Right
        anchor.margins.top: 3
        implicitWidth: 250
        implicitHeight: menuCol.implicitHeight + 10

        HyprlandFocusGrab {
            active: appleMenu.open
            windows: [appleMenu, bar]
            onCleared: appleMenu.open = false
        }

        function run(cmd) { appleMenu.open = false; Quickshell.execDetached(cmd) }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            border.width: 1
            border.color: Theme.border
            Column {
                id: menuCol
                y: 5
                width: parent.width
                MenuItem { text: "About This Computer"; onTriggered: appleMenu.run(["kitty", "--class", "about-this-mac", "--hold", "fastfetch"]) }
                MenuItem { separator: true }
                MenuItem { text: "System Settings…"; onTriggered: appleMenu.run([SysInfo.scripts + "/settings.sh"]) }
                MenuItem { text: "App Store…"; onTriggered: appleMenu.run(["gnome-software"]) }
                MenuItem { separator: true }
                MenuItem { text: "Force Quit…"; shortcut: "⌥⌘⎋"; onTriggered: { appleMenu.open = false; Apps.dispatch("hl.dsp.window.kill()") } }
                MenuItem { separator: true }
                MenuItem { text: "Sleep"; onTriggered: appleMenu.run(["systemctl", "suspend"]) }
                MenuItem { text: "Restart…"; onTriggered: appleMenu.run(["systemctl", "reboot"]) }
                MenuItem { text: "Shut Down…"; onTriggered: appleMenu.run(["systemctl", "poweroff"]) }
                MenuItem { separator: true }
                MenuItem { text: "Lock Screen"; shortcut: "⌃⌘Q"; onTriggered: appleMenu.run(["sh", "-c", "pidof hyprlock || hyprlock"]) }
                MenuItem { text: "Log Out " + (Quickshell.env("USER") || "") + "…"; shortcut: "⇧⌘Q"; onTriggered: { appleMenu.open = false; Apps.dispatch("hl.dsp.exit()") } }
            }
        }
    }

    ControlCenter {
        id: cc
        bar: bar
        anchorItem: ccBtn
    }
}
