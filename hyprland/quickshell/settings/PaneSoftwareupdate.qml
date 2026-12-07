import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Cài đặt chung → Cập nhật phần mềm (tự làm, không mở GNOME Software).
// App (Flatpak): cập nhật ngay. Hệ thống (dnf): tải về rồi khởi động lại để cài, kiểu macOS.
// Dữ liệu / hành động: scripts/software-update.py.
Column {
    id: root
    spacing: 22

    readonly property string script: SysInfo.scripts + "/software-update.py"
    property var info: null
    property bool checking: false
    property string action: ""          // "" | "apps" | "system"
    property string error: ""
    property bool confirmRestart: false
    property bool showPackages: false
    property date checkedAt

    readonly property var system: info ? info.system : []
    readonly property var apps: info ? info.apps : []
    readonly property int security: system.filter(p => p.kind === "security").length
    readonly property int total: system.length + apps.length

    function check(refresh) {
        if (listProc.running) return;
        checking = true; error = "";
        listProc.command = refresh ? [script, "list", "--refresh"] : [script, "list"];
        listProc.running = true;
    }
    Component.onCompleted: check(false)

    Process {
        id: listProc
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.info = JSON.parse(text); root.checkedAt = new Date() }
                catch (e) { root.error = Tr.t("Couldn't check for updates.", "Không kiểm tra được bản cập nhật.") }
                root.checking = false;
            }
        }
        onExited: root.checking = false
    }
    Process {
        id: actProc
        stderr: StdioCollector { id: actErr }
        onExited: code => {
            const a = root.action;
            root.action = "";
            // 126/127 = huỷ hộp thoại mật khẩu
            if (code !== 0 && code !== 126 && code !== 127)
                root.error = a === "apps" ? Tr.t("Some apps couldn't be updated.", "Có app chưa cập nhật được.")
                                          : Tr.t("System update failed.", "Cập nhật hệ thống thất bại.");
            root.check(false);
        }
    }
    function run(kind) {
        if (actProc.running) return;
        action = kind; error = ""; confirmRestart = false;
        actProc.command = [script, kind];
        actProc.running = true;
    }

    SHero {
        code: 0xF06B0; tint: "#8e8e93"
        title: root.checking && !root.info ? Tr.t("Checking for updates…", "Đang kiểm tra bản cập nhật…")
             : root.info && root.info.pending ? Tr.t("Restart to finish updating", "Khởi động lại để hoàn tất cập nhật")
             : root.total === 0 ? Tr.t("Your computer is up to date", "Máy đã được cập nhật")
             : Tr.t(root.total + (root.total === 1 ? " update available" : " updates available"), root.total + " bản cập nhật")
        text: (root.info ? About.os : "")
            + (root.checkedAt.getTime() ? " · " + Tr.t("Checked ", "Kiểm tra lúc ") + Qt.formatTime(root.checkedAt, "HH:mm") : "")
    }

    Row {
        spacing: 10
        SButton { text: root.checking ? Tr.t("Checking…", "Đang kiểm tra…") : Tr.t("Check Now", "Kiểm tra ngay")
                  enabled: !root.checking && root.action === ""; onClicked: root.check(true) }
        Text { textFormat: Text.PlainText; visible: root.error !== ""; text: root.error; color: Theme.red
               font.family: Theme.font; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
    }

    // ── App (Flatpak) ──
    SGroup {
        visible: root.apps.length > 0
        title: Tr.t("Apps", "Ứng dụng")
        footer: Tr.t("Apps update right away; reopen an app to use the new version.", "App cập nhật ngay, mở lại app để dùng bản mới.")
        SRow {
            iconCode: 0xF003B; iconTint: "#0a84ff"
            title: Tr.t(root.apps.length + (root.apps.length === 1 ? " app" : " apps"), root.apps.length + " app")
            subtitle: root.apps.map(a => a.name).join(", ")
            SButton { text: root.action === "apps" ? Tr.t("Updating…", "Đang cập nhật…") : Tr.t("Update", "Cập nhật")
                      enabled: root.action === ""; onClicked: root.run("apps") }
        }
        Repeater {
            model: root.apps
            SRow { required property var modelData
                   title: modelData.name; subtitle: modelData.id
                   Text { textFormat: Text.PlainText; text: modelData.version; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 } }
        }
    }

    // ── Hệ thống (dnf, offline) ──
    SGroup {
        visible: root.system.length > 0
        title: Tr.t("System", "Hệ thống")
        footer: (root.info && root.info.held.length > 0
                 ? Tr.t("Hyprland and Quickshell updates are held back to keep your setup working (" + root.info.held.length + "); use “cupertino-update hyprland” in Terminal. ",
                        "Bản cập nhật Hyprland/Quickshell được giữ lại để không hỏng giao diện (" + root.info.held.length + "); dùng “cupertino-update hyprland” trong Terminal. ")
                 : "")
              + Tr.t("Installs during restart, before you log in. Your password is required.",
                     "Cài trong lúc khởi động lại, trước khi đăng nhập. Cần nhập mật khẩu.")
        SRow {
            iconCode: 0xF0493; iconTint: root.security > 0 ? "#ff453a" : "#8e8e93"
            title: Tr.t(root.system.length + " system packages", root.system.length + " gói hệ thống")
            subtitle: root.security > 0 ? Tr.t(root.security + " security updates", root.security + " bản vá bảo mật") : ""
            SButton {
                visible: !root.confirmRestart
                text: root.action === "system" ? Tr.t("Downloading…", "Đang tải…") : Tr.t("Update & Restart…", "Cập nhật & Khởi động lại…")
                enabled: root.action === ""
                onClicked: root.confirmRestart = true
            }
        }
        SRow {
            visible: root.confirmRestart
            title: Tr.t("Your computer restarts when the download finishes.", "Máy sẽ khởi động lại khi tải xong.")
            subtitle: Tr.t("Save your work first.", "Hãy lưu công việc trước.")
            Row {
                spacing: 8
                SButton { text: Tr.t("Cancel", "Huỷ"); onClicked: root.confirmRestart = false }
                SButton { text: Tr.t("Restart & Update", "Khởi động lại & Cập nhật"); onClicked: root.run("system") }
            }
        }
        SRow {
            title: root.showPackages ? Tr.t("Hide Details", "Ẩn chi tiết") : Tr.t("Show Details", "Xem chi tiết")
            clickable: true; chevron: false
            onClicked: root.showPackages = !root.showPackages
        }
        Repeater {
            model: root.showPackages ? root.system : []
            SRow { required property var modelData
                   title: modelData.name
                   subtitle: modelData.repo
                   Row {
                       spacing: 8
                       Text { textFormat: Text.PlainText; visible: modelData.kind === "security"; text: Tr.t("Security", "Bảo mật")
                              color: Theme.red; font.family: Theme.font; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                       Text { textFormat: Text.PlainText; text: modelData.version; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 }
                   } }
        }
    }
}
