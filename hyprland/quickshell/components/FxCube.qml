import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services

// Hiệu ứng kiểu Compiz: chuyển Space như xoay một khối lập phương.
// Hyprland (hypr/conf/windowfx.lua, cupertino_space) phát  cupertino:fx:cube:<next|prev>:<từ>:<tới>.
// 1. Chụp màn hình hiện tại → mặt A.
// 2. Ghép mặt B: hình nền + cửa sổ của Space đích (chụp từng cửa sổ, kèm thanh tiêu đề giả)
//    + Menu Bar và Dock cắt từ mặt A.
// 3. Che màn hình bằng khối, gọi cupertino_fx_cube_go để chuyển Space thật (không animation) bên dưới.
// 4. Xoay 90° (thu nhỏ nhẹ ở giữa chừng để thấy cả hai mặt như Compiz), xong thì gỡ lớp phủ.
// Tệp này cũng báo cho Hyprland là lớp hiệu ứng đã sẵn sàng (cupertino_fx_ready).
Scope {
    id: root

    property bool busy: false
    property bool shown: false
    property int dir: 1                 // 1 = sang phải (Space sau), -1 = sang trái
    property int toWs: 1
    property real a: 0                  // góc xoay 0 → 90
    property var targetWins: []
    readonly property real rad: a * Math.PI / 180
    readonly property real cs: Math.cos(rad)
    readonly property real sn: Math.sin(rad)

    // ảnh nền hiện tại (scripts/set-wallpaper.sh ghi tệp này)
    property string wallpaper: ""
    FileView {
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/wallpaper.conf"
        watchChanges: true
        printErrors: false   // chưa có tệp (mới cài): không đọc được là bình thường
        onFileChanged: reload()
        onLoaded: {
            const m = text().match(/^\$wallpaper\s*=\s*(.+)$/m);
            root.wallpaper = m ? m[1].trim() : "";
        }
    }

    function announce() { Quickshell.execDetached(["hyprctl", "eval", "cupertino_fx_ready(true)"]) }
    Component.onCompleted: announce()
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "configreloaded") { root.announce(); return; }
            if (ev.name !== "custom") return;
            const d = ev.data || "";
            if (d.startsWith("cupertino:fx:cube:")) root.start(d.slice(18));
        }
    }

    function start(spec) {
        const f = spec.split(":");
        if (f.length !== 3 || (f[0] !== "next" && f[0] !== "prev")) return;
        const to = parseInt(f[2]);
        if (!(to >= 1)) return;
        if (busy) finish();
        dir = f[0] === "next" ? 1 : -1;
        toWs = to;
        a = 0;
        shown = false;
        win.screen = ShellState.focusedScreen;
        const mon = win.screen ? win.screen.name : "";
        // cửa sổ của Space đích, cửa sổ dưới cùng vẽ trước
        targetWins = Apps.clients
            .filter(c => c.workspace && c.workspace.id === to && c.mapped !== false && !c.hidden)
            .slice().sort((x, y) => y.focusHistoryID - x.focusHistoryID);
        busy = true;
        capLoader.active = false;
        capLoader.active = true;
    }
    function contentReady() {
        if (!busy || shown) return;
        shown = true;
        goPending = true;
    }
    // khối đã lên màn hình (khung đầu = y hệt màn hình hiện tại) → chuyển Space thật bên dưới, xoay
    property bool goPending: false
    function go() {
        if (!goPending) return;
        goPending = false;
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_fx_cube_go(${toWs})`]);
        anim.restart();
    }
    Timer { id: goAfterFrame; interval: 16; onTriggered: root.go() }
    Timer { id: goFallback; interval: 120; running: root.goPending; onTriggered: root.go() }
    function finish() {
        anim.stop();
        goPending = false;
        clearLater.restart();
    }
    Timer { id: clearLater; interval: 50; onTriggered: { root.busy = false; root.shown = false; capLoader.active = false; root.targetWins = [] } }
    // không chụp được → Hyprland tự chuyển Space sau 400 ms
    NumberAnimation {
        id: anim
        target: root; property: "a"
        from: 0; to: 90; duration: 680
        easing.type: Easing.InOutCubic
        onFinished: root.finish()
    }

    PanelWindow {
        id: win
        screen: ShellState.focusedScreen
        // Luôn giữ lớp phủ (tạo lớp phủ toàn màn hình mới mỗi lần mất ~350 ms → chuyển Space bị trễ),
        // nhưng lúc rảnh chỉ 1×1 px ở góc: không tốn GPU, không cản chế độ toàn màn hình của game/video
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

        readonly property real ww: screen ? screen.width : width
        readonly property real hh: screen ? screen.height : height
        readonly property real ox: screen ? screen.x : 0
        readonly property real oy: screen ? screen.y : 0

        Loader {
            id: capLoader
            active: false
            sourceComponent: ScreencopyView {
                captureSource: win.screen
                live: false
                width: win.ww; height: win.hh
                onHasContentChanged: if (hasContent) root.contentReady()
                Component.onCompleted: captureFrame()
            }
        }
        Connections {
            target: win.contentItem ? win.contentItem.Window.window : null
            function onFrameSwapped() { if (root.goPending && root.shown) goAfterFrame.start() }
        }

        // nền phía sau khối: hình nền làm mờ, tối nhẹ (nền đen cũ làm màn hình như nháy đen giữa chừng)
        Image {
            id: backdropSrc
            anchors.fill: parent
            visible: false
            source: root.wallpaper !== "" ? "file://" + root.wallpaper : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 640; sourceSize.height: 400     // mờ thì không cần nét: nạp nhỏ cho nhanh
            asynchronous: false
            cache: true
        }
        Rectangle { anchors.fill: parent; visible: root.shown; color: "#1c1c22" }   // khi chưa có hình nền
        MultiEffect {
            anchors.fill: parent
            visible: root.shown
            source: backdropSrc
            blurEnabled: true; blurMax: 48; blur: 1
            brightness: -0.18
        }

        // Khối: hai mặt chung một cạnh, cạnh chung ở gần người xem nhất, hai mặt ngả ra xa (phối cảnh
        // của Rotation: điểm lùi sâu z bị thu theo d/(d + z)). Tính bề ngang chiếu của từng mặt để đặt
        // cạnh chung và thu cả khối vừa màn hình; giữa chừng lùi thêm một chút như Compiz.
        readonly property real dd: ww * 2.2
        readonly property real wa: ww * root.cs * dd / (dd + ww * root.sn)    // mặt A
        readonly property real wb: ww * root.sn * dd / (dd + ww * root.cs)    // mặt B
        readonly property real edge: root.dir > 0 ? wa : wb                     // cạnh chung (trước khi thu)
        readonly property real fit: Math.min(1, ww / Math.max(1, wa + wb)) * (1 - 0.12 * Math.sin(2 * root.rad))
        Item {
            id: cube
            visible: root.shown
            width: win.wa + win.wb; height: win.hh
            transform: [
                Scale { origin.x: 0; origin.y: win.hh / 2; xScale: win.fit; yScale: win.fit },
                Translate { x: (win.ww - (win.wa + win.wb) * win.fit) / 2 }
            ]

            // mặt A (Space hiện tại): sang phải → nằm bên trái, xoay quanh cạnh phải
            Item {
                id: faceA
                width: win.ww; height: win.hh
                x: root.dir > 0 ? win.edge - win.ww : win.edge
                transform: Rotation {
                    axis { x: 0; y: 1; z: 0 }
                    distanceToPlane: win.dd
                    origin.x: root.dir > 0 ? win.ww : 0; origin.y: win.hh / 2
                    angle: root.dir > 0 ? -root.a : root.a
                }
                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: capLoader.item
                    hideSource: true
                }
                Rectangle { anchors.fill: parent; color: "black"; opacity: 0.3 * root.sn }
            }

            // mặt B (Space đích)
            Item {
                id: faceB
                width: win.ww; height: win.hh
                x: root.dir > 0 ? win.edge : win.edge - win.ww
                transform: Rotation {
                    axis { x: 0; y: 1; z: 0 }
                    distanceToPlane: win.dd
                    origin.x: root.dir > 0 ? 0 : win.ww; origin.y: win.hh / 2
                    angle: root.dir > 0 ? (90 - root.a) : -(90 - root.a)
                }
                clip: true

                Image {
                    anchors.fill: parent
                    source: root.wallpaper !== "" ? "file://" + root.wallpaper : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: win.ww; sourceSize.height: win.hh
                    asynchronous: false
                    cache: true
                }
                Repeater {
                    model: root.busy ? root.targetWins : []
                    Item {
                        id: wcard
                        required property var modelData
                        readonly property bool full: (modelData.fullscreen || 0) !== 0
                        readonly property int bar: full ? 0 : 30
                        x: modelData.at[0] - win.ox
                        y: modelData.at[1] - win.oy - bar
                        width: modelData.size[0]
                        height: modelData.size[1] + bar
                        Rectangle {
                            anchors.fill: parent
                            radius: wcard.full ? 0 : 12
                            color: Theme.dark ? "#2a2a2c" : "#ececee"
                            Row {
                                visible: !wcard.full
                                x: 12; y: 9; spacing: 8
                                Repeater {
                                    model: ["#ff5f57", "#febc2e", "#28c840"]
                                    Rectangle { required property string modelData; width: 12; height: 12; radius: 6; color: modelData }
                                }
                            }
                        }
                        ScreencopyView {
                            y: wcard.bar
                            width: parent.width; height: parent.height - wcard.bar
                            captureSource: root.toplevelFor(wcard.modelData.address)
                            live: false
                            Component.onCompleted: captureFrame()
                        }
                    }
                }
                // Menu Bar và Dock giống hệt ở mọi Space → cắt từ mặt A
                ShaderEffectSource {
                    visible: !root.targetWins.some(c => (c.fullscreen || 0) !== 0)
                    width: win.ww; height: Theme.barHeight
                    sourceItem: capLoader.item
                    sourceRect: Qt.rect(0, 0, win.ww, Theme.barHeight)
                }
                ShaderEffectSource {
                    readonly property real dockH: Theme.dockIcon + Theme.dockMargin * 2 + 16
                    visible: !root.targetWins.some(c => (c.fullscreen || 0) !== 0)
                    y: win.hh - dockH
                    width: win.ww; height: dockH
                    sourceItem: capLoader.item
                    sourceRect: Qt.rect(0, win.hh - dockH, win.ww, dockH)
                }
                Rectangle { anchors.fill: parent; color: "black"; opacity: 0.3 * root.cs }
            }
        }
    }

    function toplevelFor(a) {
        const list = Hyprland.toplevels.values;
        const want = String(a).replace(/^0x/, "");
        for (let i = 0; i < list.length; i++)
            if (list[i].address === want || "0x" + list[i].address === a) return list[i].wayland;
        return null;
    }
}
