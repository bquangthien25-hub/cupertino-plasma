import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services

// Hiệu ứng Genie của macOS khi thu nhỏ / khôi phục cửa sổ.
// Hyprland (hypr/conf/windowfx.lua) phát sự kiện
//   cupertino:genie:min:<addr>:x:y:w:h:tx:ty:tw:th       (cửa sổ gồm thanh tiêu đề → ô Dock)
//   cupertino:genie:restore:<addr>:x:y:w:h:tx:ty:tw:th   (ô Dock → cửa sổ)
// Ở đây: chụp hình cửa sổ (thu nhỏ: chụp màn hình đúng vùng cửa sổ; khôi phục: chụp chính cửa sổ
// đang ẩn), cắt thành các dải ngang rồi uốn cong như bị hút vào Dock. Thu nhỏ: có hình chụp là
// bảo Hyprland giấu cửa sổ thật ngay (cupertino_genie_hide). Khôi phục: chạy xong mới hiện cửa sổ
// thật (cupertino_genie_show). Không chụp được thì Hyprland tự xử lý sau ít lâu (dự phòng).
Scope {
    id: root

    property string mode: ""          // "min" | "restore"
    property string addr: ""
    property var src: [0, 0, 1, 1]    // cửa sổ, toạ độ toàn cục
    property var dst: [0, 0, 1, 1]    // ô Dock
    property real t: 0                // 0 = cửa sổ, 1 = trong Dock
    property bool busy: false
    property bool shown: false
    readonly property int strips: 36
    readonly property var scr: win.screen
    readonly property real ox: scr ? scr.x : 0
    readonly property real oy: scr ? scr.y : 0

    property bool whole: false      // true = chụp cả màn hình rồi cắt (xem start())

    function announce() { Quickshell.execDetached(["hyprctl", "eval", "cupertino_genie_ready(true)"]) }
    Component.onCompleted: announce()
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "configreloaded") { root.announce(); return; }
            if (ev.name !== "custom") return;
            const d = ev.data || "";
            if (d.startsWith("cupertino:genie:")) root.start(d.slice(16));
        }
    }

    function start(spec) {
        const f = spec.split(":");
        if (f.length !== 10 || (f[0] !== "min" && f[0] !== "restore") || !/^0x[0-9a-fA-F]+$/.test(f[1])) return;
        const n = f.slice(2).map(Number);
        if (n.some(v => !isFinite(v)) || n[2] <= 0 || n[3] <= 0 || n[6] <= 0 || n[7] <= 0) return;
        if (busy) finish();
        mode = f[0]; addr = f[1];
        // Thu nhỏ cửa sổ đang ở trên cùng (nút vàng, Super+M…): chụp cả màn hình rồi cắt, giữ được thanh
        // tiêu đề, bo góc, bóng. Cửa sổ đang bị che (thu nhỏ từ Dock/menu khi đang dùng app khác):
        // cắt màn hình sẽ ra nội dung cửa sổ phía trên → chụp chính cửa sổ đó.
        const act = Hyprland.activeToplevel;
        whole = mode === "min" && act !== null && ("0x" + act.address === addr || act.address === addr);
        src = n.slice(0, 4); dst = n.slice(4, 8);
        t = mode === "min" ? 0 : 1;
        shown = false;
        busy = true;
        win.screen = ShellState.focusedScreen;
        capLoader.active = false;
        capLoader.active = true;
        noContent.restart();
    }
    function contentReady() {
        if (!busy || shown) return;
        noContent.stop();
        shown = true;
        // Chỉ giấu cửa sổ thật SAU khi lớp phủ đã trình chiếu khung hình có các dải (onFrameSwapped
        // bên dưới). Giấu ngay lúc này thì có 1 khung trống: cửa sổ đã mất mà dải chưa vẽ → nháy đen.
        if (mode === "min") hidePending = true;
        anim.from = t;
        anim.to = mode === "min" ? 1 : 0;
        anim.duration = mode === "min" ? 560 : 500;
        anim.restart();
    }
    property bool hidePending: false
    function hideReal() {
        if (!hidePending) return;
        hidePending = false;
        Quickshell.execDetached(["hyprctl", "eval", `cupertino_genie_hide("${addr}")`]);
    }
    // khung đã lên màn hình → chờ thêm 1 khung cho compositor nhận rồi mới giấu
    Timer { id: hideAfterFrame; interval: 16; onTriggered: root.hideReal() }
    // dự phòng: không nhận được frameSwapped
    Timer { id: hideFallback; interval: 120; running: root.hidePending; onTriggered: root.hideReal() }
    function finish() {
        hideReal();
        anim.stop();
        if (mode === "restore") Quickshell.execDetached(["hyprctl", "eval", `cupertino_genie_show("${addr}")`]);
        mode = "";
        // để cửa sổ thật kịp hiện rồi mới gỡ lớp phủ (không nháy)
        clearLater.restart();
    }
    Timer { id: clearLater; interval: 70; onTriggered: { root.busy = false; root.shown = false; capLoader.active = false } }
    // không chụp được (app không cho chụp…): Hyprland tự giấu / hiện cửa sổ — dọn lớp phủ
    Timer { id: noContent; interval: 350; onTriggered: root.finish() }
    NumberAnimation {
        id: anim
        target: root; property: "t"
        easing.type: Easing.InOutSine
        onFinished: root.finish()
    }

    function toplevelFor(a) {
        const list = Hyprland.toplevels.values;
        for (let i = 0; i < list.length; i++)
            if ("0x" + list[i].address === a || list[i].address === a) return list[i].wayland;
        return null;
    }

    // ── Hình học Genie ──
    function clamp01(x) { return Math.max(0, Math.min(1, x)) }
    function smooth(x) { x = clamp01(x); return x * x * (3 - 2 * x) }
    // dòng v (0 = mép trên cửa sổ, 1 = mép dưới) ở thời điểm t → toạ độ y toàn cục
    function rowY(v) {
        // dòng gần Dock trượt trước, mép trên đi sau cùng
        const m = smooth((t - 0.32 + 0.22 * v) / 0.68);
        return (src[1] + v * src[3]) * (1 - m) + (dst[1] + v * dst[3]) * m;
    }
    // độ "hút" theo chiều dọc: càng gần Dock càng hẹp về bề ngang ô Dock
    function pinch(y) {
        const c = smooth(t / 0.45);
        const span = Math.max(1, dst[1] + dst[3] - src[1]);
        return smooth((y - src[1]) / span) * c;
    }
    function strip(i) {
        const v0 = i / strips, v1 = (i + 1) / strips;
        const y0 = rowY(v0), y1 = rowY(v1);
        const k = pinch((y0 + y1) / 2);
        const left = src[0] + (dst[0] - src[0]) * k;
        const right = src[0] + src[2] + (dst[0] + dst[2] - src[0] - src[2]) * k;
        return [left - ox, y0 - oy, Math.max(1, right - left), Math.max(0.5, y1 - y0 + 0.6)];
    }

    PanelWindow {
        id: win
        screen: ShellState.focusedScreen
        visible: root.busy
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell:genie"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}      // không nhận chuột: bấm xuyên qua

        Loader {
            id: capLoader
            active: false
            sourceComponent: ScreencopyView {
                // thu nhỏ cửa sổ trên cùng: chụp cả màn hình rồi cắt vùng cửa sổ (root.whole);
                // khôi phục / cửa sổ bị che: chụp chính nó
                captureSource: root.whole ? win.screen : root.toplevelFor(root.addr)
                live: false
                width: root.whole ? win.width : root.src[2]
                height: root.whole ? win.height : root.src[3]
                onHasContentChanged: if (hasContent) root.contentReady()
                Component.onCompleted: captureFrame()
            }
        }

        Connections {
            target: win.contentItem ? win.contentItem.Window.window : null
            function onFrameSwapped() { if (root.hidePending && root.shown) hideAfterFrame.start() }
        }

        Repeater {
            model: root.shown ? root.strips : 0
            ShaderEffectSource {
                required property int index
                readonly property var g: root.strip(index)
                sourceItem: capLoader.item
                hideSource: true
                smooth: true
                x: g[0]; y: g[1]; width: g[2]; height: g[3]
                opacity: 1 - 0.5 * root.clamp01((root.t - 0.82) / 0.18)
                sourceRect: root.whole
                    ? Qt.rect(root.src[0] - root.ox, root.src[1] - root.oy + index * root.src[3] / root.strips,
                              root.src[2], root.src[3] / root.strips)
                    : Qt.rect(0, index * root.src[3] / root.strips, root.src[2], root.src[3] / root.strips)
            }
        }
    }
}
