import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.services

// Bộ chuyển ứng dụng Alt+Tab. Hai kiểu (Cài đặt → Màn hình nền & Dock → Hiệu ứng, switcher.style):
//   coverflow (mặc định) — cửa sổ mới nhất của từng app xếp thành dải 3D có bóng phản chiếu;
//   icons — dải icon ứng dụng ở giữa màn hình như macOS.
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
    readonly property bool coverflow: SystemConf.get("switcher.style", "coverflow") !== "icons"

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
    function toplevelFor(a) {
        const list = Hyprland.toplevels.values;
        const want = String(a).replace(/^0x/, "");
        for (let i = 0; i < list.length; i++)
            if (list[i].address === want) return list[i].wayland;
        return null;
    }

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
        mask: Region { item: root.coverflow ? flow : panel }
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
            visible: !root.coverflow
            anchors.centerIn: parent
            width: row.width + 24
            height: win.iconSize + 24 + 34
            radius: 26
            color: Theme.glass
            LiquidGlass { radius: parent.radius }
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
        // ── Cover Flow ──
        Item {
            id: flow
            visible: root.coverflow
            anchors.fill: parent

            readonly property real cw: Math.min(win.width * 0.40, 620)     // bề ngang bìa ở giữa
            readonly property real ch: cw * 0.66
            readonly property real cy: win.height * 0.42                    // tâm dọc của dải bìa

            // nền tối, Hyprland làm mờ phía sau (layer rule quickshell.*)
            Rectangle { anchors.fill: parent; color: "black"; opacity: 0.55 }

            Repeater {
                model: root.apps
                delegate: Item {
                    id: cover
                    required property var modelData
                    required property int index
                    readonly property int off: index - root.index
                    readonly property int dist: Math.abs(off)
                    readonly property var w0: modelData.wins.length > 0 ? modelData.wins[0] : null
                    readonly property real aspect: w0 && w0.size && w0.size[1] > 0
                        ? Math.max(0.6, Math.min(2.2, w0.size[0] / w0.size[1])) : 1.5
                    // vừa khung cw × ch, giữ tỉ lệ cửa sổ
                    readonly property real bw: aspect >= flow.cw / flow.ch ? flow.cw : flow.ch * aspect
                    readonly property real bh: bw / aspect
                    visible: dist <= 5
                    z: 100 - dist
                    width: bw; height: bh
                    y: flow.cy - bh / 2
                    property real cx: off === 0 ? win.width / 2
                        : win.width / 2 + Math.sign(off) * (flow.cw * 0.62 + (dist - 1) * flow.cw * 0.2)
                    x: cx - width / 2
                    property real tilt: off === 0 ? 0 : (off < 0 ? 62 : -62)
                    property real sc: off === 0 ? 1 : 0.78
                    Behavior on cx { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on tilt { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on sc { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    transform: [
                        Rotation {
                            axis { x: 0; y: 1; z: 0 }
                            origin.x: cover.width / 2; origin.y: cover.height / 2
                            distanceToPlane: win.width * 1.6
                            angle: cover.tilt
                        },
                        Scale { origin.x: cover.width / 2; origin.y: cover.height / 2; xScale: cover.sc; yScale: cover.sc }
                    ]

                    // bìa: hình cửa sổ (chụp trực tiếp), không chụp được thì icon app
                    Item {
                        id: face
                        width: cover.width; height: cover.height
                        layer.enabled: true
                        Rectangle { anchors.fill: parent; radius: 10; color: Theme.dark ? "#2a2a2c" : "#e5e5ea" }
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: Math.min(parent.width, parent.height) * 0.4
                            source: Apps.iconFor(cover.modelData.cls)
                            visible: !shot.hasContent
                        }
                        ScreencopyView {
                            id: shot
                            anchors.fill: parent
                            live: root.revealed && cover.dist <= 3
                            captureSource: root.revealed && cover.w0 ? root.toplevelFor(cover.w0.address) : null
                        }
                        Rectangle {   // viền mảnh
                            anchors.fill: parent; radius: 10; color: "transparent"
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
                        }
                    }
                    // bóng phản chiếu: bìa lật ngược, mờ dần xuống dưới
                    ShaderEffectSource {
                        id: refl
                        sourceItem: face
                        width: cover.width; height: cover.height * 0.45
                        y: cover.height + 2
                        sourceRect: Qt.rect(0, cover.height * 0.55, cover.width, cover.height * 0.45)
                        transform: Scale { origin.y: refl.height / 2; yScale: -1 }
                        visible: false
                    }
                    Rectangle {
                        id: reflMask
                        width: refl.width; height: refl.height; visible: false
                        layer.enabled: true
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.38) }
                            GradientStop { position: 0.75; color: "transparent" }
                        }
                    }
                    MultiEffect {
                        x: refl.x; y: refl.y; width: refl.width; height: refl.height
                        source: refl
                        maskEnabled: true
                        maskSource: reflMask
                    }
                    MouseArea {
                        anchors.fill: face
                        onClicked: { root.index = cover.index; root.commit() }
                    }
                }
            }

            // tên app + tiêu đề cửa sổ đang chọn
            Column {
                readonly property var sel: root.apps[root.index]
                anchors.horizontalCenter: parent.horizontalCenter
                y: flow.cy + flow.ch / 2 + flow.ch * 0.42
                spacing: 4
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    IconImage {
                        implicitSize: 28
                        source: parent.parent.sel ? Apps.iconFor(parent.parent.sel.cls) : ""
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: parent.parent.sel ? parent.parent.sel.name : ""
                        color: "white"
                        font.family: Theme.font; font.pixelSize: 18; font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, win.width * 0.5)
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    readonly property var w: parent.sel && parent.sel.wins.length > 0 ? parent.sel.wins[0] : null
                    text: w ? (w.title || "") + (parent.sel.wins.length > 1 ? "  ·  " + parent.sel.wins.length + Tr.t(" windows", " cửa sổ") : "") : ""
                    color: Qt.rgba(1, 1, 1, 0.7)
                    font.family: Theme.font; font.pixelSize: 13
                }
            }
        }
    }
}

