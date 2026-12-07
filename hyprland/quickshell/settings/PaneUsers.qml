import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Người dùng & Nhóm: tài khoản hiện tại, ảnh đại diện (~/.face), mật khẩu.
Column {
    id: root
    spacing: 22
    Component.onCompleted: { About.load(); info.running = true }

    property string user: Quickshell.env("USER") || ""
    readonly property string facePath: Quickshell.env("HOME") + "/.face"
    property var groups: []
    property string uid: ""
    property string shell: ""
    property int faceRev: 0
    readonly property bool admin: groups.includes("wheel") || groups.includes("sudo") || groups.includes("admin")

    Process {
        id: info
        command: ["sh", "-c", "id -u; id -Gn; getent passwd \"$(id -un)\" | cut -d: -f7; id -un"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                root.uid = (l[0] || "").trim();
                root.groups = (l[1] || "").trim().split(/\s+/).filter(g => g !== "");
                root.shell = (l[2] || "").trim();
                if ((l[3] || "").trim() !== "") root.user = l[3].trim();
            }
        }
    }
    // Chọn ảnh: hộp thoại chọn tệp chuẩn của hệ thống (portal, scripts/pick-file.py), chép thành ~/.face
    Process {
        id: pick
        command: ["sh", "-c", "f=$(\"$0\" \"$1\" \"$2\" '*.png' '*.jpg' '*.jpeg' '*.webp') && [ -f \"$f\" ] && cp -f -- \"$f\" \"$HOME/.face\"",
                  SysInfo.scripts + "/pick-file.py", Tr.t("Choose a picture", "Chọn ảnh"), Tr.t("Images", "Ảnh")]
        onExited: code => {
            if (code !== 0) return;
            root.faceRev++;
            // màn hình đăng nhập Cupertino (nếu đã cài) dùng cùng ảnh đại diện
            Quickshell.execDetached([SysInfo.scripts + "/greeter.sh", "sync", "-q"]);
        }
    }

    SGroup {
        Item {
            width: parent.width
            height: 96
            Rectangle {
                id: avatar
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 64; height: 64; radius: 32
                color: "#636366"
                clip: true
                Image {
                    id: face
                    anchors.fill: parent
                    cache: false
                    source: "file://" + root.facePath + "?" + root.faceRev
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(128, 128)
                    visible: status === Image.Ready
                }
                Text {
                    textFormat: Text.PlainText
                    visible: face.status !== Image.Ready
                    anchors.centerIn: parent
                    text: root.user.charAt(0).toUpperCase()
                    color: "white"; font.family: Theme.font; font.pixelSize: 28; font.weight: Font.DemiBold
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!pick.running) pick.running = true }
            }
            Column {
                anchors.left: avatar.right; anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text { textFormat: Text.PlainText; text: About.fullName || root.user; color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { textFormat: Text.PlainText; text: root.admin ? Tr.t("Admin", "Quản trị viên") : Tr.t("Standard", "Tiêu chuẩn"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 }
            }
            SButton {
                anchors.right: parent.right; anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.t("Change Picture…", "Đổi ảnh…")
                onClicked: if (!pick.running) pick.running = true
            }
        }
    }
    SGroup {
        title: Tr.t("Account", "Tài khoản")
        SRow { title: Tr.t("Account name", "Tên tài khoản"); Text { textFormat: Text.PlainText; text: root.user; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: "UID"; Text { textFormat: Text.PlainText; text: root.uid; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Login shell", "Shell đăng nhập"); Text { textFormat: Text.PlainText; text: root.shell; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow {
            title: Tr.t("Groups", "Nhóm")
            Text { textFormat: Text.PlainText; text: root.groups.join(", "); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13
                   width: Math.min(implicitWidth, 340); elide: Text.ElideRight }
        }
        SRow {
            title: Tr.t("Password", "Mật khẩu")
            subtitle: pw.result !== "" && !pw.open ? pw.result : ""
            SButton { visible: !pw.open; text: Tr.t("Change Password…", "Đổi mật khẩu…"); onClicked: pw.start() }
        }
        // Đổi mật khẩu ngay trong Cài đặt: scripts/change-password.py chạy passwd trong pty,
        // mật khẩu đi qua stdin (không lộ trong danh sách tiến trình), không lưu ở đâu.
        Item {
            id: pw
            property bool open: false
            property bool busy: false
            property string error: ""
            property string result: ""
            width: parent.width
            height: open ? pwCol.implicitHeight : 0
            visible: open
            function start() { error = ""; result = ""; open = true; oldF.text = ""; newF.text = ""; verF.text = ""; oldF.focusInput() }
            function submit() {
                if (busy) return;
                if (newF.text.length === 0) { error = Tr.t("Enter a new password.", "Nhập mật khẩu mới."); return }
                if (newF.text !== verF.text) { error = Tr.t("The new passwords don't match.", "Hai lần nhập mật khẩu mới không khớp."); return }
                if (newF.text.includes("\n")) { error = Tr.t("Invalid password.", "Mật khẩu không hợp lệ."); return }
                error = ""; busy = true;
                pwProc.running = true;
            }
            Process {
                id: pwProc
                command: [SysInfo.scripts + "/change-password.py"]
                stdinEnabled: true
                onStarted: { write(oldF.text + "\n" + newF.text + "\n"); oldF.text = ""; newF.text = ""; verF.text = "" }
                stdout: StdioCollector {
                    onStreamFinished: {
                        let r = { ok: false, message: "" };
                        try { r = JSON.parse(text) } catch (e) {}
                        pw.busy = false;
                        if (r.ok) { pw.open = false; pw.result = Tr.t("Password changed", "Đã đổi mật khẩu") }
                        else pw.error = /authentication|incorrect|manipulation/i.test(r.message)
                                ? Tr.t("The current password is incorrect.", "Mật khẩu hiện tại không đúng.")
                                : (r.message || Tr.t("Couldn't change the password.", "Không đổi được mật khẩu."));
                    }
                }
            }
            Column {
                id: pwCol
                width: parent.width
                SRow { title: Tr.t("Current password", "Mật khẩu hiện tại")
                       STextField { id: oldF; password: true; width: 220; onAccepted: newF.focusInput() } }
                SRow { title: Tr.t("New password", "Mật khẩu mới")
                       STextField { id: newF; password: true; width: 220; onAccepted: verF.focusInput() } }
                SRow { title: Tr.t("Verify", "Nhập lại")
                       STextField { id: verF; password: true; width: 220; onAccepted: pw.submit() } }
                SRow {
                    title: pw.error
                    titleColor: Theme.red
                    Row {
                        spacing: 8
                        SButton { text: Tr.t("Cancel", "Huỷ"); enabled: !pw.busy; onClicked: { pw.open = false; pw.error = "" } }
                        SButton { text: pw.busy ? Tr.t("Changing…", "Đang đổi…") : Tr.t("Change Password", "Đổi mật khẩu")
                                  enabled: !pw.busy; onClicked: pw.submit() }
                    }
                }
            }
        }
    }
}
