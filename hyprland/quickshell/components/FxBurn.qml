import QtQuick
import QtQuick.Effects
import QtQuick.Particles
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services

// Hiệu ứng kiểu Compiz: cửa sổ bốc cháy thành tro khi đóng (nút đỏ, Alt+F4).
// Hyprland (hypr/conf/windowfx.lua, cupertino_close) phát  cupertino:fx:burn:<addr>:x:y:w:h
// (toạ độ toàn cục, gồm thanh tiêu đề). Ở đây chụp màn hình đúng vùng cửa sổ, báo Hyprland đóng thật
// (cupertino_fx_close), rồi đốt hình chụp: lửa lan từ dưới lên theo mặt nạ nhiễu (assets/burn-mask.png),
// mép cháy có viền than và viền lửa, tia lửa bay lên theo mép cháy.
// Tệp này cũng báo cho Hyprland là lớp hiệu ứng đã sẵn sàng (cupertino_fx_ready).
Scope {
    id: root

    property bool busy: false
    property bool shown: false
    property string addr: ""
    property var g: [0, 0, 1, 1]
    property real p: 0                  // 0 = nguyên vẹn, 1 = cháy hết
    readonly property var scr: win.screen
    readonly property real ox: scr ? scr.x : 0
    readonly property real oy: scr ? scr.y : 0

    function announce() { Quickshell.execDetached(["hyprctl", "eval", "cupertino_fx_ready(true)"]) }
    Component.onCompleted: announce()
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "configreloaded") { root.announce(); return; }
            if (ev.name !== "custom") return;
            const d = ev.data || "";
            if (d.startsWith("cupertino:fx:burn:")) root.start(d.slice(18));
        }
    }

    function screenAt(x, y) {
        const list = Quickshell.screens;
        for (let i = 0; i < list.length; i++) {
            const s = list[i];
            if (x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height) return s;
        }
        return ShellState.focusedScreen;
    }
    function start(spec) {
        const f = spec.split(":");
        if (f.length !== 5 || !/^0x[0-9a-fA-F]+$/.test(f[0])) return;
        const n = f.slice(1).map(Number);
        if (n.some(v => !isFinite(v)) || n[2] <= 0 || n[3] <= 0) return;
        if (busy) finish();
        addr = f[0];
        g = n;
        p = 0;
        shown = false;
        busy = true;
        win.screen = screenAt(n[0] + n[2] / 2, n[1] + n[3] / 2);
        capLoader.active = false;
        capLoader.active = true;
        noContent.restart();
    }
    function contentReady() {
        if (!busy || shown) return;
        noContent.stop();
        shown = true;
        // hình chụp đã che cửa sổ → đóng cửa sổ thật ngay
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_fx_close("${addr}")`]);
        anim.restart();
    }
    function finish() {
        anim.stop();
        busy = false;
        shown = false;
        capLoader.active = false;
    }
    // không chụp được: Hyprland tự đóng sau 250 ms, chỉ cần dọn lớp phủ
    Timer { id: noContent; interval: 400; onTriggered: root.finish() }
    NumberAnimation {
        id: anim
        target: root; property: "p"
        from: 0; to: 1; duration: 1300
        easing.type: Easing.InOutQuad
        onFinished: root.finish()
    }

    PanelWindow {
        id: win
        screen: ShellState.focusedScreen
        // Luôn giữ lớp phủ (tạo lớp phủ toàn màn hình mới mỗi lần mất ~350 ms → hiệu ứng bị trễ),
        // lúc rảnh chỉ 1×1 px ở góc: không tốn GPU, không cản chế độ toàn màn hình của game/video
        visible: true
        color: "transparent"
        anchors { top: true; left: true; bottom: root.busy; right: root.busy }
        implicitWidth: 1
        implicitHeight: 1
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell:fx"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}      // bấm xuyên qua

        Loader {
            id: capLoader
            active: false
            sourceComponent: ScreencopyView {
                captureSource: win.screen
                live: false
                width: win.screen ? win.screen.width : win.width
                height: win.screen ? win.screen.height : win.height
                onHasContentChanged: if (hasContent) root.contentReady()
                Component.onCompleted: captureFrame()
            }
        }

        Item {
            id: area
            visible: root.shown
            x: root.g[0] - root.ox; y: root.g[1] - root.oy
            width: root.g[2]; height: root.g[3]

            ShaderEffectSource {
                id: shot
                anchors.fill: parent
                sourceItem: capLoader.item
                hideSource: true
                visible: false
                sourceRect: Qt.rect(root.g[0] - root.ox, root.g[1] - root.oy, root.g[2], root.g[3])
            }
            Image {
                id: burnMask
                anchors.fill: parent
                source: Qt.resolvedUrl("../assets/burn-mask.png")
                visible: false
                smooth: true
            }
            Rectangle { id: emberFill; anchors.fill: parent; color: "#ff5a0a"; visible: false }
            Rectangle { id: hotFill; anchors.fill: parent; color: "#ffd48a"; visible: false }
            Rectangle { id: charFill; anchors.fill: parent; color: "#1c0e07"; visible: false }

            // Mép cháy, từ ngoài vào: ánh cam mờ dần → lằn đỏ rực vàng → viền than → phần còn nguyên
            MultiEffect {
                anchors.fill: parent
                source: emberFill
                maskEnabled: true
                maskSource: burnMask
                maskThresholdMin: Math.max(0, root.p - 0.05)
                maskSpreadAtMin: 0.045
                blurEnabled: true
                blur: 0.2
                blurMax: 8
                opacity: Math.min(1, root.p * 8) * 0.9
            }
            MultiEffect {
                anchors.fill: parent
                source: hotFill
                maskEnabled: true
                maskSource: burnMask
                maskThresholdMin: Math.max(0, root.p - 0.022)
                maskSpreadAtMin: 0.012
            }
            MultiEffect {
                anchors.fill: parent
                source: charFill
                maskEnabled: true
                maskSource: burnMask
                maskThresholdMin: Math.max(0, root.p - 0.01)
                maskSpreadAtMin: 0.008
            }
            // phần cửa sổ còn nguyên
            MultiEffect {
                anchors.fill: parent
                source: shot
                maskEnabled: true
                maskSource: burnMask
                maskThresholdMin: root.p
                maskSpreadAtMin: 0.015
            }

            // tia lửa bay lên dọc mép cháy (mặt nạ cháy từ dưới lên → mép ở khoảng (1 − p) chiều cao)
            ParticleSystem { id: sparks; running: root.busy }
            Emitter {
                system: sparks
                x: 0; width: parent.width
                y: parent.height * (1 - root.p) - 10; height: 20
                enabled: root.shown && root.p < 0.97
                emitRate: Math.min(420, parent.width / 2)
                lifeSpan: 900; lifeSpanVariation: 400
                size: 9; sizeVariation: 5; endSize: 1
                velocity: AngleDirection { angle: 270; angleVariation: 18; magnitude: 90; magnitudeVariation: 70 }
                acceleration: PointDirection { y: -60; xVariation: 30 }
            }
            Wander { system: sparks; xVariance: 40; pace: 120 }
            ImageParticle {
                system: sparks
                source: Qt.resolvedUrl("../assets/spark.png")
                color: "#ffb347"
                colorVariation: 0.08
                redVariation: 0.05
                greenVariation: 0.2
                alpha: 0.95
                entryEffect: ImageParticle.Fade
            }
        }
    }
}
