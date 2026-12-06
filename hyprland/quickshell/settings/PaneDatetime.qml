import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Cài đặt chung → Ngày & Giờ (timedatectl; đổi múi giờ / đồng bộ giờ qua polkit).
Column {
    id: root
    spacing: 22

    property string tz: ""
    property bool ntp: false
    property bool synced: false
    property var zones: []
    property string err: ""
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    function refresh() { if (!show.running) show.running = true }
    Component.onCompleted: { refresh(); zonesProc.running = true }

    Process {
        id: show
        command: ["timedatectl", "show", "-p", "Timezone", "-p", "NTP", "-p", "NTPSynchronized"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const l of text.split("\n")) {
                    const i = l.indexOf("="); if (i < 0) continue;
                    const k = l.slice(0, i), v = l.slice(i + 1);
                    if (k === "Timezone") root.tz = v;
                    else if (k === "NTP") root.ntp = v === "yes";
                    else if (k === "NTPSynchronized") root.synced = v === "yes";
                }
            }
        }
    }
    Process {
        id: zonesProc
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: root.zones = text.split("\n").filter(z => /^[A-Za-z0-9_+\-\/]+$/.test(z))
                                                .map(z => ({ value: z, label: z.replace(/_/g, " ") }))
        }
    }
    // Đổi cài đặt hệ thống: timedatectl tự hỏi quyền qua polkit (hộp thoại mật khẩu)
    Process {
        id: change
        stderr: StdioCollector { onStreamFinished: root.err = text.trim().split("\n").pop() || "" }
        onExited: root.refresh()
    }
    function apply(args) {
        if (change.running) return;
        err = "";
        change.command = ["timedatectl"].concat(args);
        change.running = true;
    }

    SHero {
        code: 0xF0150; tint: "#8e8e93"
        title: Tr.t("Date & Time", "Ngày & Giờ")
        text: Qt.formatDateTime(root.now, "dddd, d MMMM yyyy · HH:mm:ss")
    }
    SGroup {
        footer: root.err !== "" ? root.err : ""
        SRow {
            title: Tr.t("Set time and date automatically", "Đặt ngày giờ tự động")
            subtitle: root.ntp ? (root.synced ? Tr.t("Synchronised with a time server", "Đã đồng bộ với máy chủ giờ")
                                              : Tr.t("Waiting for a time server…", "Đang chờ máy chủ giờ…")) : ""
            MacSwitch {
                checked: root.ntp
                onToggled: v => root.apply(["set-ntp", v ? "true" : "false"])
            }
        }
        SRow {
            title: Tr.t("Time zone", "Múi giờ")
            SSelect {
                implicitWidth: 240
                options: root.zones
                value: root.tz
                onPicked: v => root.apply(["set-timezone", v])
            }
        }
    }
}
