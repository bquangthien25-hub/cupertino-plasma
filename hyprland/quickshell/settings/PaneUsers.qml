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
    // Chọn ảnh: hộp thoại chọn tệp (zenity), chép thành ~/.face
    Process {
        id: pick
        command: ["sh", "-c", "f=$(zenity --file-selection --title=\"" + Tr.t("Choose a picture", "Chọn ảnh") + "\" "
                  + "--file-filter='*.png *.jpg *.jpeg *.webp') && [ -f \"$f\" ] && cp -f -- \"$f\" \"$HOME/.face\""]
        onExited: code => { if (code === 0) root.faceRev++ }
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
            SButton {
                text: Tr.t("Change Password…", "Đổi mật khẩu…")
                // passwd cần nhập trong terminal (hỏi mật khẩu cũ) — không lưu mật khẩu ở đâu cả
                onClicked: Quickshell.execDetached(["kitty", "--class", "cupertino-passwd", "--title", Tr.t("Change Password", "Đổi mật khẩu"),
                                                    "sh", "-c", "passwd; echo; read -rp '" + Tr.t("Press Enter to close", "Nhấn Enter để đóng") + "' _"])
            }
        }
    }
}
