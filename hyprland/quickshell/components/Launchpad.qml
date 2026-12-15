import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import "paging.js" as Paging

// Launchpad: lưới toàn bộ ứng dụng trên nền làm mờ, gõ để lọc, cuộn để chuyển trang.
PanelWindow {
    id: win
    visible: ShellState.launchpadOpen
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.3)
    WlrLayershell.namespace: "quickshell:launchpad"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var apps: search.text.trim() === "" ? AppSearch.all : AppSearch.query(search.text, 200)
    // Lưới tự co theo không gian thật (màn nhỏ / scale lớn vẫn không chồng chữ):
    // mỗi ô cần tối thiểu ~96×92 px (icon + tên), tối đa 7×5 như macOS.
    readonly property int cols: Math.max(2, Math.min(7, Math.floor(viewport.width / 96)))
    readonly property int rows: Math.max(1, Math.min(5, Math.floor(viewport.height / 92)))
    readonly property int perPage: cols * rows
    readonly property int pages: Math.max(1, Math.ceil(apps.length / perPage))
    // Lật trang: touchpad kéo theo ngón tay ngay từng sự kiện, nhấc tay thì lật/trượt về (paging.js).
    // Vị trí dải trang (strip.x) đặt TRỰC TIẾP, không qua binding/Behavior: lúc kéo gán thẳng toạ độ,
    // lúc nhấc tay chạy snapAnim từ đúng chỗ đang đứng → không khựng, không nhảy.
    property var swipe: Paging.initial(0)
    readonly property int page: swipe.page
    readonly property bool moving: swipe.dragging || snapAnim.running
    function applySwipe(st, instant) {
        // vuốt tiếp khi trang còn đang trượt: bắt đầu từ chỗ đang hiển thị
        if (st.dragging && !swipe.dragging && snapAnim.running) {
            snapAnim.stop();
            st = Paging.grab(st, strip.x + st.page * viewport.width + (st.drag - swipe.drag));
        }
        swipe = st;
        if (st.dragging) { snapAnim.stop(); strip.x = -st.page * viewport.width + Paging.shown(st, pages); }
        else snapTo(st.page, instant);
    }
    function snapTo(p, instant) {
        const to = -p * viewport.width;
        snapAnim.stop();
        if (instant || Math.abs(strip.x - to) < 0.5) { strip.x = to; return; }
        snapAnim.from = strip.x;
        snapAnim.to = to;
        snapAnim.start();
    }
    function setPage(p, instant) { applySwipe(Paging.initial(Math.max(0, Math.min(pages - 1, p))), instant) }
    Timer { id: swipeIdle; interval: 120; onTriggered: win.applySwipe(Paging.release(win.swipe, viewport.width, win.pages)) }
    NumberAnimation { id: snapAnim; target: strip; property: "x"; duration: 260; easing.type: Easing.OutQuint }

    onVisibleChanged: {
        if (visible) { search.text = ""; setPage(0, true); search.forceActiveFocus(); Installer.refresh(); }
        else { ShellState.launchpadEdit = false; confirm = null; ctx = null; keepAlive.restart(); }
    }
    // Lưới icon chỉ dựng khi đang mở (trang đang xem ± 1), giữ thêm 1 phút sau khi đóng để mở lại tức
    // thì, rồi giải phóng: dựng sẵn mọi trang lúc đóng tốn ~90 MB RAM thường trực.
    readonly property bool alive: visible || keepAlive.running
    Timer { id: keepAlive; interval: 60000 }
    onPagesChanged: if (page > pages - 1) setPage(pages - 1, true)

    // Chế độ sửa (giữ chuột trên icon): icon rung, app gỡ được có ✕ — như macOS
    readonly property bool editing: ShellState.launchpadEdit
    property var confirm: null          // app đang hỏi "Xoá?"
    property string failed: ""
    property int failCode: 0

    // Menu chuột phải: Mở · Thêm vào Dock / Xoá khỏi Dock
    property var ctx: null
    property real ctxX: 0
    property real ctxY: 0
    readonly property string ctxPinKey: ctx ? (ShellState.dockPinnedIds[ctx.id] || "") : ""
    function showCtx(e, x, y) { ctx = e; ctxX = x; ctxY = y }

    function close() { ShellState.launchpadOpen = false }
    function launch(e) { close(); Apps.open(e) }
    function back() {   // Esc / bấm nền: thoát hộp thoại → thoát chế độ sửa → đóng
        if (ctx) ctx = null
        else if (confirm) { if (Installer.removing === "") confirm = null }
        else if (editing) ShellState.launchpadEdit = false
        else close()
    }
    Connections {
        target: Installer
        function onRemoved(id, ok, code) {
            if (ok) { win.confirm = null; win.failed = ""; win.failCode = 0; }
            else { win.failed = id; win.failCode = code; }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: win.back()
        onWheel: wheel => {
            const r = Paging.wheel(win.swipe, { px: wheel.pixelDelta.x, py: wheel.pixelDelta.y,
                                                ax: wheel.angleDelta.x, ay: wheel.angleDelta.y, phase: wheel.phase },
                                   viewport.width, win.pages, Date.now());
            win.applySwipe(r.state);
            if (r.needsIdleTimer) swipeIdle.restart(); else swipeIdle.stop();
        }
    }

    // ô tìm kiếm
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 48
        width: 260; height: 30; radius: 8
        color: Theme.fg(0.12)
        border.width: 1
        border.color: Theme.border
        Glyph { id: sg; x: 9; anchors.verticalCenter: parent.verticalCenter; code: 0xF002; size: 12; color: Theme.textDim }
        TextInput {
            id: search
            anchors.left: sg.right; anchors.leftMargin: 7
            anchors.right: parent.right; anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            font.family: Theme.font; font.pixelSize: 13
            clip: true
            Text { textFormat: Text.PlainText; visible: search.text === ""; text: "Search"; color: Theme.textFaint; font: search.font }
            Keys.onEscapePressed: win.back()
            Keys.onReturnPressed: if (win.apps.length > 0) win.launch(win.apps[0])
            Keys.onRightPressed: win.setPage(win.page + 1)
            Keys.onLeftPressed: win.setPage(win.page - 1)
        }
    }

    // lưới icon theo trang
    Item {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: 100
        anchors.bottomMargin: Math.min(140, parent.height * 0.18)
        anchors.leftMargin: parent.width * 0.1
        anchors.rightMargin: parent.width * 0.1
        clip: true
        onWidthChanged: if (!win.moving) strip.x = -win.page * width

        Row {
            id: strip
            Repeater {
                model: win.pages
                delegate: Grid {
                    required property int index
                    readonly property int pageIndex: index
                    width: viewport.width
                    height: viewport.height
                    columns: win.cols
                    // đang vuốt / đang trượt: trang (trang hiện tại ± 1) thành MỘT texture trên GPU,
                    // chỉ dịch texture mỗi khung hình thay vì vẽ lại từng icon + nhãn. Chế độ sửa
                    // (icon rung) cần vẽ lại liên tục nên không cache.
                    layer.enabled: win.moving && !win.editing && Math.abs(pageIndex - win.page) <= 1
                    layer.smooth: true
                    // trang ngoài tầm nhìn không cần vẽ (opacity 0: scene graph bỏ qua; visible: false
                    // sẽ làm Row xếp lại các trang)
                    opacity: Math.abs(pageIndex - win.page) <= 1 || win.moving ? 1 : 0
                    Repeater {
                        model: win.alive && Math.abs(pageIndex - win.page) <= 1
                               ? win.apps.slice(pageIndex * win.perPage, (pageIndex + 1) * win.perPage) : []
                        delegate: Item {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property bool canRemove: Installer.removable(modelData)
                            width: viewport.width / win.cols
                            height: viewport.height / win.rows
                            // rung lắc: mỗi icon lệch pha một chút như macOS
                            transform: Rotation {
                                id: wob
                                origin.x: cell.width / 2; origin.y: appIcon.y + appIcon.height / 2
                                angle: 0
                            }
                            SequentialAnimation {
                                running: win.editing && win.visible
                                loops: Animation.Infinite
                                PauseAnimation { duration: (cell.index * 37) % 120 }
                                SequentialAnimation {
                                    loops: Animation.Infinite
                                    NumberAnimation { target: wob; property: "angle"; to: -2.2; duration: 115; easing.type: Easing.InOutSine }
                                    NumberAnimation { target: wob; property: "angle"; to: 2.2; duration: 115; easing.type: Easing.InOutSine }
                                }
                                onRunningChanged: if (!running) wob.angle = 0
                            }
                            IconImage {
                                id: appIcon
                                // chừa ~26 px cho tên app bên dưới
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
                                id: appName
                                textFormat: Text.PlainText
                                anchors.top: appIcon.bottom; anchors.topMargin: 6
                                width: parent.width - 10
                                anchors.horizontalCenter: parent.horizontalCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.name
                                elide: Text.ElideRight
                                color: "white"
                                font.family: Theme.font; font.pixelSize: 12
                                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.4)
                            }
                            Rectangle {   // app mới cài: chấm xanh trước tên, như macOS
                                visible: NewApps.isNew(cell.modelData.id)
                                width: 7; height: 7; radius: 3.5
                                color: "#0a84ff"
                                x: appName.x + (appName.width - Math.min(appName.contentWidth, appName.width)) / 2 - 11
                                anchors.verticalCenter: appName.verticalCenter
                            }
                            MouseArea {
                                id: am
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                pressAndHoldInterval: 650
                                onPressAndHold: ShellState.launchpadEdit = true
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        const p = am.mapToItem(ctxLayer, mouse.x, mouse.y);
                                        win.showCtx(modelData, p.x, p.y);
                                    } else if (!win.editing) win.launch(modelData);
                                }
                            }
                            // nút ✕ góc trên trái icon
                            Rectangle {
                                visible: win.editing && cell.canRemove
                                x: appIcon.x - 6; y: appIcon.y - 6
                                width: 22; height: 22; radius: 11
                                color: xm.pressed ? "#5a5a5e" : "#8e8e93"
                                border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.25)
                                scale: visible ? 1 : 0.3
                                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                                Text { textFormat: Text.PlainText; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: "×"; color: "white"; font.pixelSize: 17; font.weight: Font.Bold }
                                MouseArea { id: xm; anchors.fill: parent; anchors.margins: -4; onClicked: { win.failed = ""; win.failCode = 0; win.confirm = cell.modelData } }
                            }
                        }
                    }
                }
            }
        }
    }

    // chấm trang
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.min(110, parent.height * 0.18) - 22
        spacing: 9
        visible: win.pages > 1
        Repeater {
            model: win.pages
            delegate: Rectangle {
                required property int index
                width: 7; height: 7; radius: 3.5
                color: index === win.page ? Theme.text : Theme.textFaint
                MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: win.setPage(index) }
            }
        }
    }

    // Hộp thoại xác nhận gỡ, kiểu macOS: "Xoá “Tên”?"
    Item {
        anchors.fill: parent
        visible: win.confirm !== null
        MouseArea { anchors.fill: parent; onClicked: win.back() }
        Rectangle {
            anchors.centerIn: parent
            width: 290; height: cc.implicitHeight + 36; radius: 14
            color: Theme.alertBg
            border.width: 1; border.color: Theme.border
            MouseArea { anchors.fill: parent }
            Column {
                id: cc
                x: 18; y: 20; width: parent.width - 36; spacing: 12
                IconImage {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64; height: 64
                    source: win.confirm ? Quickshell.iconPath(win.confirm.icon, "application-x-executable") : ""
                }
                Text {
                    textFormat: Text.PlainText
                    width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                    text: win.confirm ? Tr.t(`Delete “${win.confirm.name}”?`, `Xoá “${win.confirm.name}”?`) : ""
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                }
                Text {
                    textFormat: Text.PlainText
                    width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                    text: win.failed !== "" && win.failCode === 3
                            ? Tr.t(`Can't delete: other software needs it (${Installer.blockers}).`,
                                   `Không xoá được: phần mềm khác cần app này (${Installer.blockers}).`)
                        : win.failed !== "" ? Tr.t("Couldn't delete the app. Authentication may have been cancelled.",
                                                   "Không xoá được ứng dụng. Có thể bạn đã huỷ nhập mật khẩu.")
                        : Installer.removing !== "" ? Tr.t("Deleting…", "Đang xoá…")
                        : win.confirm && Installer.kind(win.confirm) === "appimage"
                            ? Tr.t("The app will be moved out of the Applications folder and deleted.",
                                   "Ứng dụng sẽ bị xoá khỏi thư mục Ứng dụng.")
                        : Tr.t("The app will be removed from this computer. Your documents and settings are kept. You may be asked for your password.",
                               "Ứng dụng sẽ bị gỡ khỏi máy. Tài liệu và cài đặt của bạn được giữ lại. Có thể cần nhập mật khẩu.")
                    color: win.failed !== "" ? Theme.red : Theme.textDim
                    font.family: Theme.font; font.pixelSize: 11
                }
                Row {
                    width: parent.width; spacing: 8
                    opacity: Installer.removing === "" ? 1 : 0.5
                    Rectangle {
                        width: win.failed !== "" ? parent.width : (parent.width - 8) / 2; height: 28; radius: 7
                        color: cm.pressed ? Theme.fg(0.22) : Theme.fg(0.14)
                        Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: win.failed !== "" ? "OK" : Tr.t("Cancel", "Huỷ"); color: Theme.text; font.family: Theme.font; font.pixelSize: 13 }
                        MouseArea { id: cm; anchors.fill: parent; enabled: Installer.removing === ""; onClicked: win.confirm = null }
                    }
                    Rectangle {
                        visible: win.failed === ""
                        width: (parent.width - 8) / 2; height: 28; radius: 7
                        color: dm.pressed ? Qt.darker(Theme.accent, 1.15) : Theme.accent
                        Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: Tr.t("Delete", "Xoá"); color: "white"; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                        MouseArea { id: dm; anchors.fill: parent; enabled: Installer.removing === ""; onClicked: Installer.uninstall(win.confirm) }
                    }
                }
            }
        }
    }

    // ── Menu chuột phải ──
    Item {
        id: ctxLayer
        anchors.fill: parent
        z: 100
        visible: win.ctx !== null
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: win.ctx = null }
        Rectangle {
            x: Math.min(win.ctxX, ctxLayer.width - width - 8)
            y: Math.min(win.ctxY, ctxLayer.height - height - 8)
            width: 220
            height: ctxCol.implicitHeight + 10
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            LiquidGlass { radius: parent.radius }
            border.width: 1
            border.color: Theme.border
            MouseArea { anchors.fill: parent }
            Column {
                id: ctxCol
                y: 5
                width: parent.width
                MenuItem { text: Tr.t("Open", "Mở"); onTriggered: { const e = win.ctx; win.ctx = null; if (e) win.launch(e) } }
                MenuItem { separator: true }
                MenuItem {
                    visible: win.ctxPinKey === ""
                    text: Tr.t("Add to Dock", "Thêm vào Dock")
                    onTriggered: { if (win.ctx) Prefs.pinToDock("app:" + win.ctx.id); win.ctx = null }
                }
                MenuItem {
                    visible: win.ctxPinKey !== ""
                    text: Tr.t("Remove from Dock", "Xoá khỏi Dock")
                    onTriggered: { Prefs.unpinFromDock(win.ctxPinKey); win.ctx = null }
                }
            }
        }
    }
}
