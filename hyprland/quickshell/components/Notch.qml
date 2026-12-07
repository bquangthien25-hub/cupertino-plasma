import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs
import qs.services

// Tai thỏ kiểu MacBook ở giữa Menu Bar (Cài đặt → Màn hình nền & Dock → Tai thỏ).
//  • static: khối đen bo góc, "vai" cong lõm nối vào mép màn hình như tai thỏ thật.
//  • live:   như static; khi có nhạc đang phát thì mọc hai "cánh" (ảnh bìa · sóng nhạc),
//            rê chuột vào thì nở xuống thành bảng điều khiển nhạc.
// Menu Bar chừa chỗ cho tai thỏ (TopMenuBar đọc ShellState.notchWidth), menu app không lấn vào.
PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property bool live: Prefs.notch === "live"
    // ẩn cùng Menu Bar khi thanh tự ẩn (video toàn màn hình không bị khối đen che)
    visible: Prefs.notch !== "off" && !ShellState.barHidden[modelData ? modelData.name : ""]

    anchors.top: true              // chỉ neo trên → layer-shell tự căn giữa theo chiều ngang
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:notch"
    color: "transparent"
    implicitWidth: 420
    implicitHeight: 140
    // Chỉ khối tai thỏ nhận chuột; phần trong suốt còn lại để chuột đi xuyên qua
    mask: Region { item: notch }

    // Trình phát đang chạy (ưu tiên cái đang phát)
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) || players[0] || null
    readonly property bool playing: live && player !== null && player.isPlaying
    readonly property bool expanded: live && player !== null && hover.containsMouse

    readonly property int baseW: Theme.notchWidth
    readonly property int wing: 34
    readonly property real shoulder: 6       // bán kính "vai" cong lõm ở hai góc trên
    readonly property real w: expanded ? 380 : (playing ? baseW + wing * 2 : baseW)
    readonly property real h: expanded ? 118 : Theme.barHeight

    // Menu Bar chừa chỗ theo bề rộng tai thỏ đang hiện (không tính lúc nở xuống: lúc đó đè lên)
    onPlayingChanged: ShellState.notchWidth = visible ? (playing ? baseW + wing * 2 : baseW) : 0
    onVisibleChanged: ShellState.notchWidth = visible ? (playing ? baseW + wing * 2 : baseW) : 0
    Component.onCompleted: ShellState.notchWidth = visible ? baseW : 0

    Item {
        id: notch
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.w + root.shoulder * 2
        height: root.h
        Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        Behavior on height { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }

        // Hình tai thỏ: vai lõm (r = shoulder) ở 2 góc trên, bo tròn 2 góc dưới
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                id: sp
                fillColor: "black"
                strokeWidth: 0
                strokeColor: "transparent"
                readonly property real s: root.shoulder
                readonly property real r: Math.min(root.expanded ? 22 : 10, notch.height / 2)
                readonly property real ww: notch.width
                readonly property real hh: notch.height
                startX: 0; startY: 0
                PathQuad { x: sp.s; y: sp.s; controlX: sp.s; controlY: 0 }
                PathLine { x: sp.s; y: sp.hh - sp.r }
                PathQuad { x: sp.s + sp.r; y: sp.hh; controlX: sp.s; controlY: sp.hh }
                PathLine { x: sp.ww - sp.s - sp.r; y: sp.hh }
                PathQuad { x: sp.ww - sp.s; y: sp.hh - sp.r; controlX: sp.ww - sp.s; controlY: sp.hh }
                PathLine { x: sp.ww - sp.s; y: sp.s }
                PathQuad { x: sp.ww; y: 0; controlX: sp.ww - sp.s; controlY: 0 }
                PathLine { x: 0; y: 0 }
            }
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: root.live
            // bấm tai thỏ đang thu gọn → phát / tạm dừng
            onClicked: if (!root.expanded && root.live && root.player) root.player.togglePlaying()
        }

        // ── Cánh khi đang phát (thu gọn) ──
        ClippingRectangle {
            visible: root.playing && !root.expanded
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            x: root.shoulder + 12; anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20; radius: 5
            color: "#333"
            Image {
                anchors.fill: parent
                source: root.player ? (root.player.trackArtUrl || "") : ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true
            }
            Glyph { anchors.centerIn: parent; visible: !root.player || !root.player.trackArtUrl; code: 0xF075A; size: 12; color: "#8e8e93" }
        }
        Row {   // sóng nhạc nhảy theo nhịp (giả lập, như macOS/iPhone)
            visible: root.playing && !root.expanded
            anchors.right: parent.right; anchors.rightMargin: root.shoulder + 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    width: 3; radius: 1.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.accent
                    height: 4
                    SequentialAnimation on height {
                        running: root.playing && !root.expanded
                        loops: Animation.Infinite
                        NumberAnimation { to: 14 - index * 2; duration: 260 + index * 70; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 4; duration: 300 + index * 50; easing.type: Easing.InOutSine }
                    }
                }
            }
        }

        // ── Nở xuống: bảng điều khiển nhạc ──
        Item {
            anchors.fill: parent
            anchors.leftMargin: root.shoulder + 18; anchors.rightMargin: root.shoulder + 18
            anchors.topMargin: Theme.barHeight - 2; anchors.bottomMargin: 14
            visible: opacity > 0
            opacity: root.expanded && notch.height > 90 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            ClippingRectangle {
                id: art
                width: 58; height: 58; radius: 12
                anchors.verticalCenter: parent.verticalCenter
                color: "#2c2c2e"
                Image {
                    anchors.fill: parent
                    source: root.player ? (root.player.trackArtUrl || "") : ""
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                }
                Glyph { anchors.centerIn: parent; visible: !root.player || !root.player.trackArtUrl; code: 0xF075A; size: 24; color: "#8e8e93" }
            }
            Column {
                anchors.left: art.right; anchors.leftMargin: 14
                anchors.right: controls.left; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text {
                    textFormat: Text.PlainText
                    width: parent.width; elide: Text.ElideRight
                    text: root.player ? (root.player.trackTitle || root.player.identity) : ""
                    color: "white"; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                }
                Text {
                    textFormat: Text.PlainText
                    width: parent.width; elide: Text.ElideRight
                    text: root.player ? (root.player.trackArtist || root.player.identity) : ""
                    color: "#a1a1a6"; font.family: Theme.font; font.pixelSize: 12
                }
            }
            Row {
                id: controls
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 16
                Glyph { code: 0xF04AE; size: 20; color: "white"
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: if (root.player) root.player.previous() } }
                Glyph { code: root.player && root.player.isPlaying ? 0xF03E4 : 0xF040A; size: 24; color: "white"
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: if (root.player) root.player.togglePlaying() } }
                Glyph { code: 0xF04AD; size: 20; color: "white"
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: if (root.player) root.player.next() } }
            }
        }
    }
}
