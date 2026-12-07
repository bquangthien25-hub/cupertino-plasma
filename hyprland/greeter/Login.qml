import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Giao diện đăng nhập kiểu macOS, cùng bố cục với màn hình khoá (hypr/hyprlock.conf):
// hình nền làm mờ, ngày + giờ lớn ở trên, ảnh đại diện + tên + ô mật khẩu ở dưới,
// nút Ngủ / Khởi động lại / Tắt máy dưới cùng, chọn phiên (Hyprland, GNOME…) ở góc phải.
Item {
    id: root

    // ── Môi trường ──
    readonly property bool test: Quickshell.env("CUPERTINO_GREETER_TEST") !== null && Quickshell.env("CUPERTINO_GREETER_TEST") !== ""
    readonly property string assets: Quickshell.shellDir + "/assets"
    // hình nền + ảnh đại diện của từng người dùng (scripts/greeter.sh sync chép sang; greeter không đọc được /home)
    readonly property string dataDir: Quickshell.env("CUPERTINO_GREETER_DATA") || "/var/lib/cupertino-greeter"
    readonly property string statePath: Quickshell.env("CUPERTINO_GREETER_STATE") || (Quickshell.env("HOME") + "/.cupertino-greeter.json")
    readonly property bool vi: Qt.locale().name.startsWith("vi") || (Quickshell.env("LANG") || "").startsWith("vi")
    function t(v, e) { return vi ? v : e }

    // ── Người dùng (/etc/passwd: uid 1000–59999, có shell đăng nhập) ──
    property var users: []          // [{name, real}]
    property int sel: -1            // người đang chọn; -1 = đang ở danh sách
    property bool other: false      // "Người dùng khác…": tự gõ tên
    property int hover: 0           // ô được chọn bằng phím ←/→ trong danh sách
    readonly property bool picking: sel < 0 && !other
    readonly property string userName: other ? userField.text.trim() : (sel >= 0 && sel < users.length ? users[sel].name : "")
    FileView {
        path: Quickshell.env("CUPERTINO_GREETER_PASSWD") || "/etc/passwd"   // biến môi trường: chỉ để chạy thử
        onLoaded: {
            const out = [];
            for (const line of text().split("\n")) {
                const f = line.split(":");
                if (f.length < 7) continue;
                const uid = parseInt(f[2]);
                if (!(uid >= 1000 && uid < 60000) || /(nologin|false)$/.test(f[6])) continue;
                out.push({ name: f[0], real: (f[4] || "").split(",")[0].trim() || f[0] });
            }
            root.users = out;
            root.restore();
        }
    }

    // ── Phiên (/usr/share/wayland-sessions) ──
    property var sessions: []       // [{id, name, exec, desktop}]
    property int sess: 0
    Process {
        running: true
        command: ["sh", "-c", "grep -H -E '^(Name|Exec|DesktopNames|NoDisplay|Hidden)=' /usr/share/wayland-sessions/*.desktop"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^(.*\/([^/]+)\.desktop):(\w+)=(.*)$/);
                    if (!m) continue;
                    const s = map[m[2]] || (map[m[2]] = { id: m[2] });
                    s[m[3]] = m[4].trim();
                }
                const out = [];
                for (const id in map) {
                    const s = map[id];
                    if (!s.Exec || s.NoDisplay === "true" || s.Hidden === "true") continue;
                    // bản "uwsm-managed" không dùng được với cấu hình này (xem hyprland/README.md)
                    if (/uwsm/.test(id) || /uwsm/.test(s.Exec)) continue;
                    out.push({ id: id, name: s.Name || id, exec: s.Exec, desktop: s.DesktopNames || s.Name || id });
                }
                out.sort((a, b) => (b.id === "hyprland") - (a.id === "hyprland") || a.name.localeCompare(b.name));
                root.sessions = out;
                root.restore();
            }
        }
    }

    // ── Nhớ người dùng + phiên lần trước ──
    property var saved: ({})
    property bool restored: false
    FileView {
        id: stateFile
        path: root.statePath
        printErrors: false
        onLoaded: { try { root.saved = JSON.parse(text()) } catch (e) { root.saved = {} } root.restore() }
        onLoadFailed: root.restore()
    }
    function restore() {
        if (users.length === 0 || sessions.length === 0) return;
        const u = users.findIndex(x => x.name === saved.user);
        const s = sessions.findIndex(x => x.id === saved.session);
        if (s >= 0) sess = s;
        if (restored) return;
        restored = true;
        hover = Math.max(0, u);
        // một người dùng → vào thẳng ô mật khẩu; nhiều người → danh sách như macOS
        if (users.length === 1) choose(0);
    }
    function remember() {
        stateFile.setText(JSON.stringify({ user: userName, session: sessions[sess] ? sessions[sess].id : "" }));
    }

    // ── Đăng nhập qua greetd ──
    property bool busy: false
    property string pending: ""     // mật khẩu chờ gửi khi greetd hỏi
    property bool sentPending: false
    property string prompt: ""      // câu hỏi thêm của PAM (mã OTP…) nếu có
    property bool promptEcho: false
    property string error: ""
    property string info: ""

    function choose(i) {
        sel = i; other = false; error = ""; info = "";
        pw.text = "";
        pw.forceActiveFocus();
    }
    function chooseOther() {
        sel = -1; other = true; error = ""; info = "";
        userField.text = ""; pw.text = "";
        userField.forceActiveFocus();
    }
    function back() {
        if (busy) cancel();
        if (users.length < 2 && !other) return;
        other = false; sel = -1; error = ""; prompt = ""; pw.text = "";
        list.forceActiveFocus();
    }
    function cancel() {
        if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession();
        busy = false; prompt = ""; sentPending = false;
    }
    function submit() {
        if (prompt !== "") {          // đang trả lời câu hỏi thêm của PAM
            const r = pw.text;
            pw.text = ""; prompt = ""; busy = true;
            Greetd.respond(r);
            return;
        }
        if (busy || userName === "" || sessions.length === 0) return;
        if (!Greetd.available) { error = t("Không kết nối được greetd", "Can't reach greetd"); return; }
        error = ""; info = "";
        pending = pw.text; sentPending = false; busy = true;
        Greetd.createSession(userName);
    }
    function fail(msg) {
        // greetd + Quickshell tự đặt lại phiên sau auth_error → chỉ huỷ nếu sau đó vẫn còn mở
        busy = false; prompt = ""; sentPending = false;
        Qt.callLater(() => { if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession() });
        error = msg;
        pw.text = "";
        shake.restart();
        pw.forceActiveFocus();
    }
    Connections {
        target: Greetd
        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (!responseRequired) { if (isError) root.error = message; else root.info = message; return; }
            if (!root.sentPending && !echoResponse) {       // câu hỏi đầu tiên là mật khẩu → gửi luôn
                root.sentPending = true;
                Greetd.respond(root.pending);
                root.pending = "";
                return;
            }
            // PAM hỏi thêm (OTP, đổi mật khẩu hết hạn…) → hỏi người dùng trong chính ô nhập
            root.busy = false;
            root.prompt = message.replace(/:\s*$/, "");
            root.promptEcho = echoResponse;
            pw.text = "";
            pw.forceActiveFocus();
        }
        function onAuthFailure(message) {
            root.fail(root.t("Mật khẩu không đúng", "Incorrect password"));
        }
        function onError(message) {
            root.fail(message);
        }
        function onReadyToLaunch() {
            root.remember();
            leave.restart();
        }
    }
    // mờ dần rồi mới mở phiên, như macOS
    SequentialAnimation {
        id: leave
        NumberAnimation { target: ui; property: "opacity"; to: 0; duration: 320; easing.type: Easing.InCubic }
        ScriptAction {
            script: {
                const s = root.sessions[root.sess];
                const cmd = s.exec.split(/\s+/).filter(a => a !== "" && !/^%[a-zA-Z]$/.test(a));
                Greetd.launch(cmd, [
                    "XDG_SESSION_TYPE=wayland",
                    "XDG_SESSION_DESKTOP=" + s.id,
                    "XDG_CURRENT_DESKTOP=" + s.desktop.replace(/;+$/, "").replace(/;/g, ":")
                ], !root.test);
                if (root.test) { root.info = "✓ " + cmd.join(" "); root.busy = false; ui.opacity = 1; }
            }
        }
    }

    function power(action) {
        if (test) { info = "systemctl " + action + t(" (chế độ thử: không chạy)", " (test mode: not run)"); return; }
        Quickshell.execDetached(["systemctl", action]);
    }

    // ── Đồng hồ ──
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ── Hình nền: của người đang chọn (hoặc người đăng nhập lần trước), không có thì hình nền mặc định ──
    // (không đổi theo con trỏ khi rê qua danh sách → khỏi nháy)
    readonly property string wallUser: userName !== "" ? userName : (saved.user || "")
    property int wallIdx: 0
    readonly property var wallSources: [dataDir + "/" + wallUser + "/wallpaper", dataDir + "/wallpaper"]
    onWallUserChanged: wallIdx = 0
    Rectangle { anchors.fill: parent; color: "#1c1c22" }
    Image {
        id: wall
        anchors.fill: parent
        visible: false
        source: root.wallIdx < root.wallSources.length ? "file://" + root.wallSources[root.wallIdx] : ""
        sourceSize.width: 1920          // làm mờ thì không cần nét; cố định để đổi cỡ cửa sổ không nạp lại ảnh
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        onStatusChanged: if (status === Image.Error) root.wallIdx++
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        visible: wall.status === Image.Ready
        blurEnabled: true
        blurMax: 64
        blur: 0.85
        brightness: -0.12
        saturation: 0.15
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }

    Item {
        id: ui
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { enabled: !leave.running; NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

        // ── Ngày + giờ ──
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(root.height * 0.085)
            text: { const s = Qt.locale().toString(root.now, "dddd, d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1) }
            color: Qt.rgba(1, 1, 1, 0.78)
            font.family: "Inter Display"
            font.pixelSize: 24
            font.weight: Font.Medium
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: date.bottom
            anchors.topMargin: -8
            text: Qt.formatTime(root.now, "H:mm")
            color: Qt.rgba(1, 1, 1, 0.92)
            font.family: "Inter Display"
            font.pixelSize: Math.round(Math.min(150, root.height * 0.15))
            font.weight: Font.DemiBold
        }

        // ── Chọn phiên (góc trên bên phải) ──
        Rectangle {
            id: sessBtn
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 16
            visible: root.sessions.length > 0
            height: 28
            width: sessRow.implicitWidth + 24
            radius: 14
            color: sessMa.containsMouse || sessMenu.visible ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.14)
            Row {
                id: sessRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sessions[root.sess] ? root.sessions[root.sess].name : ""
                    color: "white"
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12; height: 12
                    source: root.assets + "/chevron.svg"
                    sourceSize: Qt.size(24, 24)
                }
            }
            MouseArea {
                id: sessMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sessMenu.visible = !sessMenu.visible
            }
        }
        Rectangle {
            id: sessMenu
            visible: false
            z: 10
            anchors.top: sessBtn.bottom
            anchors.topMargin: 6
            anchors.right: sessBtn.right
            width: Math.max(200, sessCol.implicitWidth + 12)
            height: sessCol.implicitHeight + 12
            radius: 10
            color: Qt.rgba(0.16, 0.16, 0.18, 0.92)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            Column {
                id: sessCol
                x: 6; y: 6
                width: parent.width - 12
                Repeater {
                    model: root.sessions
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: sessCol.width
                        implicitWidth: sessName.implicitWidth + 44
                        height: 28
                        radius: 6
                        color: itemMa.containsMouse ? "#0a84ff" : "transparent"
                        Image {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14
                            visible: index === root.sess
                            source: root.assets + "/check.svg"
                            sourceSize: Qt.size(28, 28)
                        }
                        Text {
                            id: sessName
                            x: 30
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name
                            color: "white"
                            font.family: "Inter"
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: itemMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { root.sess = index; sessMenu.visible = false; root.remember() }
                        }
                    }
                }
            }
        }

        // chế độ thử: nhắc mật khẩu giả
        Rectangle {
            visible: root.test
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 16
            height: 28
            width: testText.implicitWidth + 24
            radius: 14
            color: Qt.rgba(1, 0.6, 0.04, 0.85)
            Text {
                id: testText
                anchors.centerIn: parent
                text: root.t("CHẾ ĐỘ THỬ — mật khẩu: test · Ctrl+Q để thoát", "TEST MODE — password: test · Ctrl+Q to quit")
                color: "black"
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }

        // ── Danh sách người dùng (khi có nhiều tài khoản) ──
        ListView {
            id: list
            visible: root.picking
            focus: root.picking
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: power.top
            anchors.bottomMargin: Math.round(root.height * 0.08)
            orientation: ListView.Horizontal
            interactive: false
            spacing: 28
            width: Math.min(contentWidth, root.width - 80)
            height: 150
            model: root.users.length > 1 ? root.users.length + 1 : 0
            currentIndex: root.hover
            delegate: Item {
                id: tile
                required property int index
                readonly property bool isOther: index === root.users.length
                readonly property bool current: ListView.isCurrentItem
                width: 120; height: 150
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 96; height: 96
                    scale: tileMa.pressed ? 0.95 : tile.current ? 1.06 : 1
                    Behavior on scale { NumberAnimation { duration: 140 } }
                    Avatar {
                        anchors.fill: parent
                        visible: !tile.isOther
                        user: tile.isOther ? "" : root.users[tile.index].name
                        dataDir: root.dataDir
                        assets: root.assets
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: tile.isOther
                        radius: width / 2
                        color: Qt.rgba(1, 1, 1, 0.16)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.18)
                        Text {
                            anchors.centerIn: parent
                            text: "…"
                            color: "white"
                            font.family: "Inter"
                            font.pixelSize: 34
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -4
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: Qt.rgba(1, 1, 1, 0.7)
                        visible: tile.current && list.activeFocus
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 108
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: tile.isOther ? root.t("Người dùng khác…", "Other…") : root.users[tile.index].real
                    color: "white"
                    font.family: "Inter"
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: tileMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.hover = tile.index
                    onClicked: tile.isOther ? root.chooseOther() : root.choose(tile.index)
                }
            }
            Keys.onLeftPressed: root.hover = Math.max(0, root.hover - 1)
            Keys.onRightPressed: root.hover = Math.min(root.users.length, root.hover + 1)
            function pick() { root.hover === root.users.length ? root.chooseOther() : root.choose(root.hover) }
            Keys.onReturnPressed: pick()
            Keys.onEnterPressed: pick()
        }

        // ── Một người dùng: ảnh + tên + ô mật khẩu ──
        Column {
            id: card
            visible: !root.picking
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: power.top
            anchors.bottomMargin: Math.round(root.height * 0.07)
            spacing: 14

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 120
                user: root.other ? "" : root.userName
                dataDir: root.dataDir
                assets: root.assets
            }
            Text {
                visible: !root.other
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.sel >= 0 && root.users[root.sel] ? root.users[root.sel].real : ""
                color: "white"
                font.family: "Inter Display"
                font.pixelSize: 26
                font.weight: Font.DemiBold
            }
            // tên đăng nhập (Người dùng khác…)
            Rectangle {
                visible: root.other
                anchors.horizontalCenter: parent.horizontalCenter
                width: 240; height: 34; radius: 17
                color: Qt.rgba(1, 1, 1, 0.2)
                border.width: 1
                border.color: userField.activeFocus ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.16)
                TextInput {
                    id: userField
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 16
                    verticalAlignment: TextInput.AlignVCenter
                    color: "white"
                    font.family: "Inter"
                    font.pixelSize: 14
                    selectionColor: "#0a84ff"
                    selectByMouse: true
                    enabled: !root.busy
                    KeyNavigation.tab: pw
                    Keys.onReturnPressed: pw.forceActiveFocus()
                    Keys.onEnterPressed: pw.forceActiveFocus()
                    Keys.onEscapePressed: root.back()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: userField.text === ""
                        text: root.t("Tên người dùng", "User name")
                        color: Qt.rgba(1, 1, 1, 0.6)
                        font: userField.font
                    }
                }
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 240 + 2 * 44; height: 34
                // nút quay lại danh sách
                Rectangle {
                    visible: root.users.length > 1 || root.other
                    x: 0
                    width: 34; height: 34; radius: 17
                    color: backMa.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.16)
                    Image {
                        anchors.centerIn: parent
                        width: 16; height: 16
                        source: root.assets + "/back.svg"
                        sourceSize: Qt.size(32, 32)
                    }
                    MouseArea {
                        id: backMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.back()
                    }
                }
                Rectangle {
                    id: field
                    x: 44
                    width: 240; height: 34; radius: 17
                    color: Qt.rgba(1, 1, 1, 0.2)
                    border.width: 1
                    border.color: pw.activeFocus ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.16)
                    opacity: root.busy ? 0.6 : 1
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    transform: Translate { id: shakeT }
                    TextInput {
                        id: pw
                        anchors.fill: parent
                        anchors.leftMargin: 16; anchors.rightMargin: 38
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: root.prompt !== "" && root.promptEcho ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "●"
                        passwordMaskDelay: 0
                        color: "white"
                        font.family: "Inter"
                        font.pixelSize: echoMode === TextInput.Password ? 11 : 14
                        font.letterSpacing: echoMode === TextInput.Password ? 2 : 0
                        selectionColor: "#0a84ff"
                        focus: !root.picking && !root.other
                        enabled: !root.busy
                        onTextChanged: if (text !== "") root.error = ""
                        Keys.onReturnPressed: root.submit()
                        Keys.onEnterPressed: root.submit()
                        Keys.onEscapePressed: text !== "" ? text = "" : root.back()
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: pw.text === ""
                            text: root.prompt !== "" ? root.prompt : root.t("Nhập mật khẩu", "Enter Password")
                            color: Qt.rgba(1, 1, 1, 0.6)
                            font.family: "Inter"
                            font.pixelSize: 14
                        }
                    }
                    // nút → (hiện khi đã gõ)
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24; height: 24; radius: 12
                        color: goMa.containsMouse ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.3)
                        opacity: pw.text !== "" || root.busy ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Image {
                            id: goIcon
                            anchors.centerIn: parent
                            width: 14; height: 14
                            source: root.assets + (root.busy ? "/restart.svg" : "/arrow.svg")
                            sourceSize: Qt.size(28, 28)
                            RotationAnimator on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                            onSourceChanged: rotation = 0
                        }
                        MouseArea {
                            id: goMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: pw.text !== ""
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.submit()
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 16
                text: root.error !== "" ? root.error : root.info
                color: root.error !== "" ? "#ffb4ae" : Qt.rgba(1, 1, 1, 0.75)
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }
        SequentialAnimation {
            id: shake
            loops: 1
            NumberAnimation { target: shakeT; property: "x"; to: -12; duration: 50 }
            NumberAnimation { target: shakeT; property: "x"; to: 10; duration: 70 }
            NumberAnimation { target: shakeT; property: "x"; to: -7; duration: 70 }
            NumberAnimation { target: shakeT; property: "x"; to: 4; duration: 60 }
            NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 50 }
        }

        // ── Ngủ / Khởi động lại / Tắt máy ──
        Row {
            id: power
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(root.height * 0.04)
            spacing: 20
            PowerButton { icon: root.assets + "/sleep.svg"; label: root.t("Ngủ", "Sleep"); onClicked: root.power("suspend") }
            PowerButton { icon: root.assets + "/restart.svg"; label: root.t("Khởi động lại", "Restart"); onClicked: root.power("reboot") }
            PowerButton { icon: root.assets + "/power.svg"; label: root.t("Tắt máy", "Shut Down"); onClicked: root.power("poweroff") }
        }
    }

    // bấm ra ngoài thì đóng menu chọn phiên
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: sessMenu.visible = false
    }
    // chế độ thử: điều khiển từ ngoài (quickshell ipc -p greeter call greeter password test)
    IpcHandler {
        target: "greeter"
        enabled: root.test
        function password(text: string): void { pw.text = text; root.submit() }
        function pickUser(i: int): void { if (i < 0) root.back(); else root.choose(i) }
        function state(): string { return JSON.stringify({ user: root.userName, busy: root.busy, error: root.error, info: root.info, greetd: Greetd.state }) }
    }
    Shortcut {
        enabled: root.test
        sequence: "Ctrl+Q"
        onActivated: Qt.quit()
    }
}
