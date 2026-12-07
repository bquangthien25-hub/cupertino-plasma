import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services

// Hiệu ứng kiểu Compiz: cửa sổ mới "lượn" tới — từ xa, hơi ngả ra sau, rồi dựng thẳng đúng chỗ.
// Hyprland (hypr/conf/windowfx.lua) làm cửa sổ mới trong suốt và phát
//   cupertino:fx:glide:<addr>:x:y:w:h:bar   (toạ độ toàn cục, gồm thanh tiêu đề cao `bar`)
// Ở đây chụp chính cửa sổ (liên tục, để thấy app vẽ dần), vẽ kèm thanh tiêu đề giả có 3 nút,
// chạy hiệu ứng rồi gọi cupertino_fx_reveal cho cửa sổ thật hiện ra.
Scope {
    id: root

    property bool busy: false
    property bool shown: false
    property string addr: ""
    property var g: [0, 0, 1, 1]
    property int bar: 0
    property real t: 0                  // 0 = bắt đầu lượn, 1 = đúng chỗ
    readonly property var scr: win.screen
    readonly property real ox: scr ? scr.x : 0
    readonly property real oy: scr ? scr.y : 0

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name !== "custom") return;
            const d = ev.data || "";
            if (d.startsWith("cupertino:fx:glide:")) root.start(d.slice(19));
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
    function toplevelFor(a) {
        const list = Hyprland.toplevels.values;
        for (let i = 0; i < list.length; i++)
            if ("0x" + list[i].address === a || list[i].address === a) return list[i].wayland;
        return null;
    }
    function start(spec) {
        const f = spec.split(":");
        if (f.length !== 6 || !/^0x[0-9a-fA-F]+$/.test(f[0])) return;
        const n = f.slice(1).map(Number);
        if (n.some(v => !isFinite(v)) || n[2] <= 0 || n[3] <= 0) return;
        if (busy) finish();
        addr = f[0];
        g = n.slice(0, 4);
        bar = Math.max(0, Math.min(60, n[4]));
        t = 0;
        shown = false;
        busy = true;
        win.screen = screenAt(n[0] + n[2] / 2, n[1] + n[3] / 2);
        capLoader.active = false;
        hasShot = false;
        retry.count = 0;
        retry.restart();
        // Chỉ lượn khi đã chụp được khung hình đầu của app: lượn trước thì thấy một khung đen trống
        // (app chưa vẽ xong) rồi nội dung mới nháy vào. App vẽ chậm quá 600 ms → hiện thẳng, không lượn.
        noShot.restart();
    }
    Timer { id: noShot; interval: 600; onTriggered: if (root.busy && !root.hasShot && !settle.running) root.finish() }
    // toplevel của cửa sổ mới có thể chưa có trong danh sách ngay lúc sự kiện tới → thử lại vài lần
    Timer {
        id: retry
        property int count: 0
        interval: 30
        onTriggered: {
            if (!root.busy) return;
            if (root.toplevelFor(root.addr)) { capLoader.active = true; reshoot.tries = 0; reshoot.restart(); return; }
            if (++count < 20) restart();
        }
    }
    Timer {
        id: reshoot
        property int tries: 0
        interval: 35
        onTriggered: {
            if (!root.busy || root.hasShot || !capLoader.item || capLoader.item.hasContent) return;
            capLoader.active = false;
            capLoader.active = true;
            if (++tries < 14) restart();
        }
    }
    property bool hasShot: false
    // Khung đầu của nhiều app (GTK4, Electron) chỉ là nền trống → chờ thêm chút cho app vẽ xong
    // giao diện (bản chụp chạy live nên lúc lượn đã là nội dung thật)
    function contentReady() {
        if (!busy || hasShot || settle.running) return;
        settle.restart();
    }
    Timer {
        id: settle
        interval: 100
        onTriggered: {
            if (!root.busy) return;
            root.hasShot = true;
            noShot.stop();
            root.shown = true;
            anim.restart();
        }
    }
    function finish() {
        anim.stop();
        noShot.stop();
        settle.stop();
        if (addr !== "") Quickshell.execDetached(["hyprctl", "eval", `cupertino_fx_reveal("${addr}")`]);
        addr = "";
        clearLater.restart();
    }
    // cửa sổ thật hiện ra rồi mới gỡ lớp phủ (không nháy)
    Timer { id: clearLater; interval: 60; onTriggered: { root.busy = false; root.shown = false; capLoader.active = false } }
    NumberAnimation {
        id: anim
        target: root; property: "t"
        from: 0; to: 1; duration: 400
        easing.type: Easing.OutCubic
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
        mask: Region {}

        Item {
            id: card
            visible: root.shown
            x: root.g[0] - root.ox; y: root.g[1] - root.oy
            width: root.g[2]; height: root.g[3]
            opacity: Math.min(1, root.t * 2.2)
            transform: [
                Rotation {   // ngả ra sau quanh mép dưới, dựng dần lên
                    axis { x: 1; y: 0; z: 0 }
                    origin.x: card.width / 2; origin.y: card.height
                    angle: 32 * (1 - root.t)
                },
                Scale {
                    origin.x: card.width / 2; origin.y: card.height
                    xScale: 0.82 + 0.18 * root.t; yScale: 0.82 + 0.18 * root.t
                },
                Translate { y: 60 * (1 - root.t) }
            ]

            // nội dung bo góc như cửa sổ thật
            Item {
                id: content
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Rectangle {
                    width: parent.width; height: root.bar
                    visible: root.bar > 0
                    color: Theme.dark ? "#2a2a2c" : "#ececee"
                    Row {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Repeater {
                            model: ["#ff5f57", "#febc2e", "#28c840"]
                            Rectangle { required property string modelData; width: 12; height: 12; radius: 6; color: modelData }
                        }
                    }
                }
                Rectangle {   // nền cửa sổ trong lúc chờ chụp
                    y: root.bar
                    width: parent.width; height: parent.height - root.bar
                    color: Theme.dark ? "#1e1e20" : "#ffffff"
                }
                Loader {
                    id: capLoader
                    opacity: root.hasShot ? 1 : 0
                    active: false
                    y: root.bar
                    width: parent.width; height: parent.height - root.bar
                    // Cửa sổ vừa mở có thể chưa vẽ khung đầu: lúc đó chụp lỗi và phiên chụp chết hẳn
                    // → reshoot (bên dưới) tạo lại bộ chụp vài lần cho tới khi có hình.
                    sourceComponent: ScreencopyView {
                        captureSource: root.toplevelFor(root.addr)
                        live: true
                        anchors.fill: parent
                        onHasContentChanged: if (hasContent) root.contentReady()
                    }
                }
            }
            Rectangle { id: roundMask; anchors.fill: parent; radius: 12; visible: false; layer.enabled: true }
            MultiEffect {
                anchors.fill: parent
                source: content
                maskEnabled: true
                maskSource: roundMask
                shadowEnabled: true
                shadowOpacity: 0.45 * root.t
                shadowBlur: 0.8
                shadowVerticalOffset: 8
            }
        }
    }
}
