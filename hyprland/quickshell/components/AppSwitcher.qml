import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.services

// Bộ chuyển ứng dụng Alt+Tab, giao diện kiểu macOS: dải icon ứng dụng ở giữa màn hình.
// Giữ Alt, bấm Tab / Shift+Tab để chọn, nhả Alt để chuyển;
// Alt+Esc = huỷ. Bấm nhanh Alt+Tab rồi nhả: chuyển qua lại hai app gần nhất (không hiện dải).
// Hyprland gửi sự kiện "cupertino:switcher:<next|prev|commit|cancel|quit>" (keybinds.lua),
// nên dải không cần chiếm bàn phím.
Scope {
    id: root
    property bool active: false
    property bool revealed: false        // chỉ hiện dải khi giữ Alt lâu hơn một chút
    property var apps: []                // [{ cls, name, wins }]
    property int index: 0

    function build() {
        const order = Apps.clients
            .filter(c => c.workspace && (c.workspace.id > 0 || c.workspace.name === "special:minimized") && c.mapped !== false)
            .slice().sort((a, b) => a.focusHistoryID - b.focusHistoryID);
        const out = [];
        const idx = {};
        for (const c of order) {
            const cls = c.class || c.initialClass;
            if (!cls) continue;
            if (idx[cls] === undefined) { idx[cls] = out.length; out.push({ cls: cls, name: Apps.nameFor(cls), wins: [] }); }
            out[idx[cls]].wins.push(c);
        }
        return out;
    }
    function step(d) {
        if (!active) {
            apps = build();
            if (apps.length === 0) return;
            index = apps.length > 1 ? (d > 0 ? 1 : apps.length - 1) : 0;
            active = true;
            revealTimer.restart();
        } else if (apps.length > 0) {
            index = (index + d + apps.length) % apps.length;
            revealed = true;
        }
        failsafe.restart();
    }
    function commit() {
        if (!active) return;
        const a = apps[index];
        close();
        if (a && index !== 0) {
            Apps.activate(a.wins);
            Apps.dispatch("hl.dsp.window.bring_to_top()");
        }
    }
    function quitSelected() {
        const a = apps[index];
        if (!a) return;
        for (const w of a.wins) Apps.dispatch(`hl.dsp.window.close({ window = "address:${w.address}" })`);
        apps = apps.filter((_, i) => i !== index);
        if (apps.length === 0) { close(); return; }
        index = Math.min(index, apps.length - 1);
        failsafe.restart();
    }
    function close() { active = false; revealed = false; revealTimer.stop(); failsafe.stop() }

    Timer { id: revealTimer; interval: 130; onTriggered: if (root.active) root.revealed = true }
    // Phòng khi không nhận được sự kiện nhả Alt: tự chọn sau 3 giây không thao tác
    Timer { id: failsafe; interval: 3000; onTriggered: root.commit() }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            const d = event.data || "";
            if (!d.startsWith("cupertino:switcher:")) return;
            switch (d.slice(19)) {
            case "next": root.step(1); break;
            case "prev": root.step(-1); break;
            case "commit": root.commit(); break;
            case "cancel": root.close(); break;
            case "quit": root.quitSelected(); break;
            }
        }
    }

    PanelWindow {
        id: win
        screen: ShellState.focusedScreen
        visible: root.revealed
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region { item: panel }
        WlrLayershell.namespace: "quickshell:appswitcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        readonly property int iconSize: {
            const n = Math.max(1, root.apps.length);
            const maxW = (screen ? screen.width : 1440) - 80;
            return Math.max(48, Math.min(96, Math.floor((maxW - 24) / n) - 24));
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: row.width + 24
            height: win.iconSize + 24 + 34
            radius: 26
            color: Theme.glass
            border.width: 1
            border.color: Theme.border

            Row {
                id: row
                x: 12; y: 12
                spacing: 0
                Repeater {
                    model: root.apps
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property bool sel: index === root.index
                        width: win.iconSize + 24
                        height: win.iconSize + 34
                        Rectangle {
                            visible: parent.sel
                            x: 2; y: -4
                            width: parent.width - 4; height: win.iconSize + 12
                            radius: 18
                            color: Theme.fg(0.16)
                        }
                        IconImage {
                            x: 12; y: 2
                            implicitSize: win.iconSize
                            source: Apps.iconFor(modelData.cls)
                            opacity: modelData.wins.every(w => w.workspace.name === "special:minimized") ? 0.55 : 1
                        }
                        // tên app dưới icon đang chọn (app chỉ có cửa sổ ẩn: icon mờ đi)
                        Text {
                            textFormat: Text.PlainText
                            visible: parent.sel
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            width: Math.min(implicitWidth, 220)
                            elide: Text.ElideRight
                            text: modelData.name
                            color: Theme.text
                            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: { root.index = parent.index; failsafe.restart() }
                            onClicked: { root.index = parent.index; root.commit() }
                        }
                    }
                }
            }
        }
    }
}
