import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs
import qs.services

// App MacLand: xem phiên bản, kiểm tra bản mới trên GitHub, xem có gì mới, cập nhật một chạm
// (scripts/macland-update.sh), nâng bộ Hyprland/Quickshell (cupertino-update hyprland), cài lại / gỡ.
// Mở: Launchpad → MacLand, Cài đặt → Giới thiệu, hoặc quickshell ipc call macland open.
FloatingWindow {
    id: win
    title: "MacLand"
    implicitWidth: 560
    implicitHeight: 600
    minimumSize: Qt.size(480, 460)
    color: "transparent"
    onVisibleChanged: if (!visible) ShellState.maclandOpen = false

    readonly property string sel: 'title:^MacLand$'
    readonly property string script: SysInfo.scripts + "/macland-update.sh"
    readonly property string root: Quickshell.env("HOME") + "/.local/share/cupertino-plasma"

    // ── Trạng thái ──
    property var info: ({})
    property bool checking: false
    property string phase: "idle"          // idle | updating | done | failed
    property var log: []
    function check() {
        if (checking || phase === "updating") return;
        checking = true;
        infoProc.running = true;
    }
    Component.onCompleted: check()
    Process {
        id: infoProc
        command: [win.script, "info"]
        stdout: StdioCollector { onStreamFinished: { try { win.info = JSON.parse(text) } catch (e) { win.info = { error: "?" } } win.checking = false } }
    }
    Process {
        id: updProc
        command: [win.script, "update"]
        stdout: SplitParser { onRead: line => win.addLog(line) }
        stderr: SplitParser { onRead: line => win.addLog(line) }
        onExited: code => {
            win.phase = code === 0 ? "done" : "failed";
            if (code === 0) Quickshell.execDetached(["notify-send", "-a", "MacLand", "-i", win.root + "/hyprland/quickshell/assets/macland.png",
                                                     Tr.t("MacLand is up to date", "MacLand đã được cập nhật"),
                                                     Tr.t("The desktop reloads by itself.", "Giao diện tự nạp lại.")]);
            win.check();
        }
    }
    function addLog(line) { const l = log.concat([line]); log = l.length > 400 ? l.slice(-400) : l }
    function update() { log = []; phase = "updating"; updProc.running = true }
    function terminal(cmd) {
        // lệnh cần sudo: mở Terminal để người dùng nhập mật khẩu
        Quickshell.execDetached(["sh", "-c", "for t in ptyxis kgx gnome-terminal kitty foot; do command -v $t >/dev/null && break; done; "
                                 + "case $t in ptyxis) exec ptyxis -- bash -c \"$0; read -p '⏎'\" ;; kgx|gnome-terminal) exec $t -- bash -c \"$0; read -p '⏎'\" ;; "
                                 + "*) exec $t bash -c \"$0; read -p '⏎'\" ;; esac", cmd]);
    }

    // Quickshell build cho bản Qt khác bản đang cài (scripts/quickshell-rebuild.sh) → thẻ cảnh báo + nút Build lại
    property var qs: ({})
    Process {
        id: qsProc
        running: true
        command: [SysInfo.scripts + "/quickshell-rebuild.sh", "check"]
        stdout: StdioCollector { onStreamFinished: { try { win.qs = JSON.parse(text) } catch (e) {} } }
    }

    readonly property int behind: info.behind || 0
    readonly property bool upToDate: info.git && !info.error && behind === 0

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.windowBg
        border.width: 1
        border.color: Theme.border

        TrafficLights {
            x: 14; y: 14
            onCloseClicked: ShellState.maclandOpen = false
            onMinimizeClicked: Quickshell.execDetached(["hyprctl", "eval", `cupertino_minimize(hl.get_window("${win.sel}"))`])
            onZoomClicked: Quickshell.execDetached(["hyprctl", "eval", `cupertino_zoom(hl.get_window("${win.sel}"))`])
        }

        Column {
            id: head
            anchors.horizontalCenter: parent.horizontalCenter
            y: 34
            spacing: 6
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "../assets/macland.png"
                width: 104; height: 104
                sourceSize: Qt.size(208, 208)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: "MacLand"
                color: Theme.text; font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: Tr.t("Version ", "Phiên bản ") + (win.info.version || (win.info.git === undefined ? "…" : Tr.t("in development", "đang phát triển")))
                      + (win.info.version && win.info.date ? " · " + win.info.date : "")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
            }
        }

        // ── Trạng thái + nút chính ──
        Rectangle {
            id: status
            x: 24; width: parent.width - 48
            anchors.top: head.bottom; anchors.topMargin: 18
            height: 64; radius: 10
            color: Theme.groupBg
            border.width: 1; border.color: Theme.groupBorder
            Row {
                x: 14; anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Item {
                    width: 28; height: 28
                    anchors.verticalCenter: parent.verticalCenter
                    BusyIndicator { anchors.fill: parent; running: win.checking || win.phase === "updating"; visible: running }
                    Glyph {
                        anchors.centerIn: parent
                        visible: !win.checking && win.phase !== "updating"
                        code: win.info.error || win.phase === "failed" ? 0xF0026 : win.upToDate ? 0xF05E0 : 0xF06B0
                        size: 24
                        color: win.info.error || win.phase === "failed" ? Theme.orange : win.upToDate ? Theme.green : Theme.accent
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: status.width - 200
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: win.phase === "updating" ? Tr.t("Updating…", "Đang cập nhật…")
                            : win.checking ? Tr.t("Checking for updates…", "Đang kiểm tra bản mới…")
                            : win.phase === "failed" ? Tr.t("The update didn't finish", "Cập nhật chưa xong")
                            : !win.info.git ? Tr.t("Not installed from git", "Không cài từ git")
                            : win.info.error ? Tr.t("Couldn't reach GitHub", "Không kết nối được GitHub")
                            : win.upToDate ? Tr.t("MacLand is up to date", "MacLand đã là bản mới nhất")
                            : Tr.t("MacLand " + (win.info.latest || "") + " is available", "Đã có MacLand " + (win.info.latest || ""))
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: win.phase === "failed" ? Tr.t("See the details below.", "Xem chi tiết bên dưới.")
                            : win.info.error ? win.info.error
                            : (win.info.dirty || []).length > 0 ? Tr.t("You have local changes: ", "Có thay đổi riêng: ") + win.info.dirty.join(", ")
                            : Tr.t("Updates keep your settings and never touch system packages.", "Cập nhật giữ nguyên cài đặt, không đụng gói hệ thống.")
                        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
            Btn {
                anchors.right: parent.right; anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                primary: win.behind > 0 && win.phase !== "updating"
                enabled: !win.checking && win.phase !== "updating"
                text: win.behind > 0 ? Tr.t("Update Now", "Cập nhật ngay") : Tr.t("Check Again", "Kiểm tra lại")
                onClicked: win.behind > 0 ? win.update() : win.check()
            }
        }

        // ── Có gì mới / tiến trình ──
        Text {
            id: listTitle
            x: 26
            anchors.top: status.bottom; anchors.topMargin: 16
            textFormat: Text.PlainText
            text: win.phase === "updating" || win.phase === "failed" ? Tr.t("Progress", "Tiến trình")
                : win.behind > 0 ? Tr.t("What's New", "Có gì mới") : Tr.t("Release notes appear here when a new version is out.", "Khi có bản phát hành mới, ghi chú hiện ở đây.")
            color: win.behind > 0 || win.phase !== "idle" ? Theme.text : Theme.textDim
            font.family: Theme.font; font.pixelSize: 13; font.weight: win.behind > 0 || win.phase !== "idle" ? Font.Bold : Font.Normal
        }
        Rectangle {
            id: box
            x: 24; width: parent.width - 48
            anchors.top: listTitle.bottom; anchors.topMargin: 8
            anchors.bottom: qsCard.visible ? qsCard.top : footer.top; anchors.bottomMargin: 14
            radius: 10
            color: Theme.groupBg
            border.width: 1; border.color: Theme.groupBorder
            visible: win.behind > 0 || win.phase !== "idle"
            ListView {
                id: lv
                anchors.fill: parent; anchors.margins: 10
                clip: true
                model: win.phase === "updating" || win.phase === "failed" ? win.log : (win.info.changes || [])
                onCountChanged: if (win.phase === "updating") positionViewAtEnd()
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
                delegate: Item {
                    required property var modelData
                    readonly property bool isLog: typeof modelData === "string"
                    width: lv.width
                    height: isLog ? logT.implicitHeight + 2 : 26
                    Text {
                        id: logT
                        visible: parent.isLog
                        width: parent.width
                        wrapMode: Text.WrapAnywhere
                        textFormat: Text.PlainText
                        text: parent.isLog ? parent.modelData : ""
                        color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 11
                    }
                    Row {
                        visible: !parent.isLog
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Rectangle { visible: !(parent.parent.modelData || {}).head; width: 6; height: 6; radius: 3; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            width: lv.width - 110; elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: parent.parent.isLog ? "" : parent.parent.modelData.subject
                            color: Theme.text; font.family: Theme.font
                            font.pixelSize: !parent.parent.isLog && parent.parent.modelData.head ? 13 : 12
                            font.weight: !parent.parent.isLog && parent.parent.modelData.head ? Font.Bold : Font.Normal
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: parent.parent.isLog ? "" : parent.parent.modelData.date
                            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                }
            }
        }

        // ── Quickshell lệch bản Qt ──
        Rectangle {
            id: qsCard
            visible: win.qs.mismatch === true
            x: 24; width: parent.width - 48
            anchors.bottom: footer.top; anchors.bottomMargin: 14
            height: visible ? 64 : 0; radius: 10
            color: Theme.groupBg
            border.width: 1; border.color: Theme.groupBorder
            Row {
                x: 14; anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Glyph { anchors.verticalCenter: parent.verticalCenter; code: 0xF0026; size: 24; color: Theme.orange }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: qsCard.width - 190
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: Tr.t("Quickshell needs a rebuild", "Quickshell cần build lại")
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: Tr.t("Built for Qt " + win.qs.built + ", the system has Qt " + win.qs.system + ". The menu bar and Dock may crash.",
                                   "Build cho Qt " + win.qs.built + ", máy đang có Qt " + win.qs.system + ". Menu Bar và Dock có thể bị crash.")
                        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                    }
                }
            }
            Btn {
                anchors.right: parent.right; anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                primary: true
                text: Tr.t("Rebuild…", "Build lại…")
                onClicked: Quickshell.execDetached([SysInfo.scripts + "/quickshell-rebuild.sh", "open"])
            }
        }

        // ── Chân: nâng Hyprland, cài lại, gỡ, GitHub ──
        Flow {
            id: footer
            x: 24; width: parent.width - 48
            anchors.bottom: parent.bottom; anchors.bottomMargin: 18
            spacing: 8
            Btn { text: Tr.t("Update Hyprland…", "Nâng Hyprland…"); onClicked: win.terminal("cupertino-update hyprland") }
            Btn { text: Tr.t("Reinstall / Remove…", "Cài lại / Gỡ…"); onClicked: Quickshell.execDetached([win.root + "/setup.sh"]) }
            Btn { text: "GitHub"; onClicked: Qt.openUrlExternally("https://github.com/bquangthien25-hub/macland") }
        }
    }

    component Btn: Rectangle {
        id: b
        property string text
        property bool primary: false
        signal clicked()
        implicitWidth: bt.implicitWidth + 24
        implicitHeight: 26
        radius: 6
        opacity: enabled ? 1 : 0.45
        color: primary ? (bma.pressed ? Qt.darker(Theme.accent, 1.2) : Theme.accent)
                       : (bma.pressed ? Theme.fg(0.22) : bma.containsMouse ? Theme.fg(0.17) : Theme.fg(0.12))
        Text { id: bt; anchors.centerIn: parent; textFormat: Text.PlainText; text: b.text; color: b.primary ? "white" : Theme.text; font.family: Theme.font; font.pixelSize: 12 }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; enabled: b.enabled; onClicked: b.clicked() }
    }
}
