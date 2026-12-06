// Launchpad + System menu (lấy cảm hứng từ macOS) cho KDE Plasma — Cupertino Plasma — Quickshell, một file độc lập.
// Chạy:   qs -p ~/.local/share/cupertino-plasma/kde/quickshell
// Bật/tắt: qs -p ~/.local/share/cupertino-plasma/kde/quickshell ipc call launchpad toggle
//          qs -p ~/.local/share/cupertino-plasma/kde/quickshell ipc call systemmenu toggle
// Nền = hình nền desktop của Plasma làm mờ; lưới tối đa 7×5 mỗi trang; gõ để lọc;
// cuộn / vuốt 2 ngón ngang / phím ←→ để chuyển trang; Esc hoặc bấm chỗ trống để đóng.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root
    property bool open: false
    property string wallpaper: ""

    // ── Bảng màu / font (giống Launchpad bên Hyprland) ──
    readonly property string font: "Inter"
    readonly property color text: "#f5f5f7"
    readonly property color textDim: Qt.rgba(1, 1, 1, 0.55)
    readonly property color textFaint: Qt.rgba(1, 1, 1, 0.35)
    readonly property color border: Qt.rgba(1, 1, 1, 0.18)
    readonly property color accent: "#0a84ff"
    readonly property color separator: Qt.rgba(1, 1, 1, 0.22)
    readonly property color glassStrong: Qt.rgba(0.14, 0.14, 0.16, 0.94)

    // ── System menu (bấm logo góc trên trái) ──
    property bool menuOpen: false
    function run(cmd) { menuOpen = false; Quickshell.execDetached(cmd) }
    function qdbus(args) { run(["qdbus-qt6"].concat(args)) }

    IpcHandler {
        target: "systemmenu"
        function toggle(): void { root.menuOpen = !root.menuOpen; if (root.menuOpen) root.open = false }
        function open(): void { root.menuOpen = true; root.open = false }
        function close(): void { root.menuOpen = false }
    }

    component MenuItem: Item {
        id: mi
        property string text: ""
        property string shortcut: ""
        property bool separator: false
        signal triggered()
        width: parent ? parent.width : 250
        height: separator ? 11 : 26
        Rectangle {
            visible: mi.separator
            anchors.centerIn: parent
            width: parent.width - 20; height: 1
            color: root.separator
        }
        Rectangle {
            visible: !mi.separator
            anchors.fill: parent
            anchors.leftMargin: 5; anchors.rightMargin: 5
            radius: 5
            color: ma.containsMouse ? root.accent : "transparent"
            Text {
                anchors.left: parent.left; anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: mi.text; color: root.text
                font.family: root.font; font.pixelSize: 13
            }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: mi.shortcut
                color: ma.containsMouse ? root.text : root.textDim
                font.family: root.font; font.pixelSize: 13
            }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            enabled: !mi.separator
            hoverEnabled: true
            onClicked: mi.triggered()
        }
    }

    // Lớp trong suốt phủ màn hình để bấm ra ngoài là đóng System menu; menu nằm dưới logo.
    PanelWindow {
        id: menuWin
        visible: root.menuOpen
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "quickshell:systemmenu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.menuOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.menuOpen = false }
        Item {
            anchors.fill: parent
            focus: root.menuOpen
            Keys.onEscapePressed: root.menuOpen = false
        }

        Rectangle {
            id: menuBox
            x: 6; y: 33
            width: 260
            height: menuCol.implicitHeight + 10
            radius: 10
            color: root.glassStrong
            border.width: 1
            border.color: root.border
            opacity: root.menuOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
            MouseArea { anchors.fill: parent }   // không cho click xuyên xuống lớp đóng menu
            Column {
                id: menuCol
                y: 5
                width: parent.width
                MenuItem { text: "About This Computer"; onTriggered: root.run(["kinfocenter"]) }
                MenuItem { separator: true }
                MenuItem { text: "System Settings…"; onTriggered: root.run(["systemsettings"]) }
                MenuItem { text: "App Store…"; onTriggered: root.run(["plasma-discover"]) }
                MenuItem { separator: true }
                MenuItem { text: "Force Quit…"; shortcut: "Ctrl+Alt+Esc"
                    onTriggered: root.qdbus(["org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", "Kill Window"]) }
                MenuItem { separator: true }
                MenuItem { text: "Sleep"; onTriggered: root.run(["systemctl", "suspend"]) }
                MenuItem { text: "Restart…"; onTriggered: root.qdbus(["org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt.promptReboot"]) }
                MenuItem { text: "Shut Down…"; onTriggered: root.qdbus(["org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt.promptShutDown"]) }
                MenuItem { separator: true }
                MenuItem { text: "Lock Screen"; shortcut: "Meta+L"; onTriggered: root.run(["loginctl", "lock-session"]) }
                MenuItem { text: "Log Out " + (Quickshell.env("USER") || "") + "…"
                    onTriggered: root.qdbus(["org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt.promptLogout"]) }
            }
        }
    }

    function toggle() { open ? hide() : show() }
    function show() { menuOpen = false; wallpaperReader.running = true; open = true }
    function hide() { open = false }

    IpcHandler {
        target: "launchpad"
        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function close(): void { root.hide() }
    }

    // Đọc hình nền hiện tại của Plasma (file:///…) mỗi lần mở
    Process {
        id: wallpaperReader
        command: ["sh", "-c", "grep -m1 '^Image=' \"$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc\" | cut -d= -f2-"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p !== "") root.wallpaper = p.startsWith("file://") || p.startsWith("/") ? p : "";
            }
        }
    }

    // ── Danh sách & tìm kiếm ứng dụng ──
    readonly property var allApps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.id !== "cupertino-launchpad")
        .slice().sort((a, b) => a.name.localeCompare(b.name))

    function score(e, q) {
        const name = (e.name || "").toLowerCase();
        if (name === q) return 1000;
        if (name.startsWith(q)) return 800 - name.length;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 600 - name.length;
        if (name.includes(q)) return 400 - name.length;
        const extra = [e.genericName || "", (e.keywords || []).join(" "), e.id || "", e.comment || ""].join(" ").toLowerCase();
        if (extra.includes(q)) return 200;
        let i = 0;
        for (const ch of name) if (ch === q[i]) i++;
        if (i === q.length) return 100 - name.length;
        return -1;
    }
    function query(t) {
        const q = t.trim().toLowerCase();
        if (q === "") return allApps;
        return allApps.map(e => ({ e: e, s: score(e, q) }))
            .filter(x => x.s >= 0).sort((a, b) => b.s - a.s).map(x => x.e);
    }

    PanelWindow {
        id: win
        // Hiện/ẩn do ta tự quản (không dùng "open || fadeOut.running": lúc đóng biểu thức đó
        // thoáng bằng false trước khi fadeOut kịp chạy → cửa sổ bị huỷ rồi tạo lại = giật).
        // Đóng xong vẫn giữ surface (trong suốt, chuột bấm xuyên qua) thêm 2 phút để lần mở
        // sau hiện ngay, không phải dựng lại cửa sổ + shader blur.
        property bool mapped: false
        visible: mapped
        mask: Region { width: root.open ? win.width : 0; height: root.open ? win.height : 0 }
        Timer { id: unmapTimer; interval: 120000; onTriggered: if (!root.open) win.mapped = false }
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "quickshell:launchpad"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property var apps: root.query(search.text)
        readonly property int cols: Math.max(2, Math.min(7, Math.floor(viewport.width / 96)))
        readonly property int rows: Math.max(1, Math.min(5, Math.floor(viewport.height / 92)))
        readonly property int perPage: cols * rows
        readonly property int pages: Math.max(1, Math.ceil(apps.length / perPage))
        property int page: 0
        property real wheelAcc: 0

        onAppsChanged: page = 0
        Connections {
            target: root
            function onOpenChanged() {
                if (root.open) {
                    unmapTimer.stop(); win.mapped = true;
                    search.text = ""; win.page = 0; win.wheelAcc = 0;
                    fadeOut.stop(); fadeIn.restart(); search.forceActiveFocus();
                } else {
                    fadeIn.stop(); fadeOut.restart(); unmapTimer.restart();
                }
            }
        }

        function launch(e) { e.execute(); root.hide() }
        function nextPage() { page = Math.min(page + 1, pages - 1) }
        function prevPage() { page = Math.max(page - 1, 0) }

        Item {
            id: scene
            anchors.fill: parent
            opacity: 0

            // Nền: hình nền làm mờ + phủ tối, như macOS. Nền đen đặc phía dưới và ảnh tràn
            // ra ngoài mép để blur không làm mép trong suốt (lộ thanh menu phía sau).
            Rectangle { anchors.fill: parent; color: "black" }
            Image {
                id: wp
                anchors.fill: parent
                anchors.margins: -80
                source: root.wallpaper
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize.width: 1280   // ảnh nhỏ: blur nhanh, đằng nào cũng mờ
                visible: false
            }
            MultiEffect {
                anchors.fill: wp
                source: wp
                visible: wp.status === Image.Ready
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                saturation: 0.15
                brightness: -0.12
            }
            Rectangle {   // dự phòng khi chưa có hình nền + lớp tối
                anchors.fill: parent
                color: wp.status === Image.Ready ? Qt.rgba(0, 0, 0, 0.22) : Qt.rgba(0.08, 0.08, 0.1, 0.92)
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.hide()
                onWheel: wheel => {
                    const d = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y) ? wheel.angleDelta.x : wheel.angleDelta.y;
                    win.wheelAcc += d;
                    if (win.wheelAcc <= -120) { win.nextPage(); win.wheelAcc = 0; }
                    else if (win.wheelAcc >= 120) { win.prevPage(); win.wheelAcc = 0; }
                }
            }

            Item {
                id: content
                anchors.fill: parent
                scale: 1.08

                // Ô tìm kiếm
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 48
                    width: 260; height: 30; radius: 8
                    color: Qt.rgba(1, 1, 1, 0.14)
                    border.width: 1
                    border.color: root.border
                    Text {
                        id: sg
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        text: "⌕"; color: root.textDim; font.pixelSize: 16
                    }
                    TextInput {
                        id: search
                        anchors.left: sg.right; anchors.leftMargin: 7
                        anchors.right: parent.right; anchors.rightMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.text
                        font.family: root.font; font.pixelSize: 13
                        clip: true
                        Text { visible: search.text === ""; text: "Search"; color: root.textFaint; font: search.font }
                        Keys.onEscapePressed: root.hide()
                        Keys.onReturnPressed: if (win.apps.length > 0) win.launch(win.apps[0])
                        Keys.onRightPressed: win.nextPage()
                        Keys.onLeftPressed: win.prevPage()
                    }
                }

                // Lưới icon theo trang
                Item {
                    id: viewport
                    anchors.fill: parent
                    anchors.topMargin: 110
                    anchors.bottomMargin: Math.min(150, parent.height * 0.18)
                    anchors.leftMargin: parent.width * 0.1
                    anchors.rightMargin: parent.width * 0.1
                    clip: true

                    Row {
                        x: -win.page * viewport.width
                        Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                        Repeater {
                            model: win.pages
                            delegate: Grid {
                                required property int index
                                readonly property int pageIndex: index
                                width: viewport.width
                                height: viewport.height
                                columns: win.cols
                                Repeater {
                                    model: win.apps.slice(pageIndex * win.perPage, (pageIndex + 1) * win.perPage)
                                    delegate: Item {
                                        required property var modelData
                                        width: viewport.width / win.cols
                                        height: viewport.height / win.rows
                                        IconImage {
                                            id: appIcon
                                            readonly property real s: Math.max(24, Math.min(parent.width * 0.62, parent.height - 30, 96))
                                            width: s; height: s
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            y: 4
                                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                                            asynchronous: true
                                            mipmap: true
                                            scale: am.pressed ? 0.9 : 1
                                            Behavior on scale { NumberAnimation { duration: 80 } }
                                        }
                                        Text {
                                            anchors.top: appIcon.bottom; anchors.topMargin: 6
                                            width: parent.width - 10
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            horizontalAlignment: Text.AlignHCenter
                                            text: modelData.name
                                            elide: Text.ElideRight
                                            color: root.text
                                            font.family: root.font; font.pixelSize: 12
                                            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.4)
                                        }
                                        MouseArea { id: am; anchors.fill: parent; onClicked: win.launch(modelData) }
                                    }
                                }
                            }
                        }
                    }
                }

                // Chấm trang
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.min(150, parent.height * 0.18) - 30
                    spacing: 10
                    visible: win.pages > 1
                    Repeater {
                        model: win.pages
                        delegate: Rectangle {
                            required property int index
                            width: 8; height: 8; radius: 4
                            color: index === win.page ? root.text : root.textFaint
                            MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: win.page = index }
                        }
                    }
                }
            }
        }

        // Mở: phóng nhẹ từ ngoài vào + hiện dần (giống macOS); đóng: mờ dần
        ParallelAnimation {
            id: fadeIn
            NumberAnimation { target: scene; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { target: content; property: "scale"; from: 1.08; to: 1; duration: 260; easing.type: Easing.OutCubic }
        }
        ParallelAnimation {
            id: fadeOut
            NumberAnimation { target: scene; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: content; property: "scale"; to: 1.06; duration: 160; easing.type: Easing.InCubic }
        }
    }
}
