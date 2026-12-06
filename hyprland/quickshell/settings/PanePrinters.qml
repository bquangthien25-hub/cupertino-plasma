import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Máy in & Máy quét: máy in của CUPS (lpstat), máy in mặc định (lpoptions),
// in trang thử, xoá hàng đợi. Thêm máy in: giao diện web của CUPS (không cần GNOME/KDE).
Column {
    id: root
    spacing: 22

    property var printers: []      // [{ name, state, jobs }]
    property string def: ""
    property bool cups: true
    property string msg: ""

    function refresh() { if (!list.running) list.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 5000; running: true; repeat: true; onTriggered: root.refresh() }

    Process {
        id: list
        command: ["sh", "-c", "lpstat -r 2>/dev/null | grep -q \"scheduler is running\" || { echo NOCUPS; exit 0; }; "
                  + "echo \"DEF $(lpstat -d 2>/dev/null | sed -n 's/^[^:]*: *//p')\"; "
                  + "LC_ALL=C lpstat -p 2>/dev/null | while read -r w name rest; do [ \"$w\" = printer ] || continue; "
                  + "s=idle; case $rest in *disabled*) s=disabled;; *printing*) s=printing;; esac; "
                  + "echo \"P $name $s $(lpstat -o \"$name\" 2>/dev/null | wc -l)\"; done"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []; let d = ""; let cups = true;
                for (const l of text.split("\n")) {
                    if (l === "NOCUPS") cups = false;
                    else if (l.startsWith("DEF ")) d = l.slice(4).trim();
                    else if (l.startsWith("P ")) {
                        const f = l.split(" ");
                        out.push({ name: f[1], state: f[2], jobs: parseInt(f[3]) || 0 });
                    }
                }
                // "no system default destination" → không có mặc định
                root.def = /\s/.test(d) ? "" : d;
                root.printers = out; root.cups = cups;
            }
        }
    }
    function run(cmd, done) {
        Quickshell.execDetached(cmd);
        msg = done;
        clearMsg.restart();
        refreshSoon.restart();
    }
    Timer { id: refreshSoon; interval: 800; onTriggered: root.refresh() }
    Timer { id: clearMsg; interval: 4000; onTriggered: root.msg = "" }
    function stateText(p) {
        if (p.state === "disabled") return Tr.t("Paused", "Tạm dừng");
        if (p.state === "printing") return Tr.t("Printing", "Đang in");
        return p.jobs > 0 ? Tr.t("Jobs waiting: ", "Đang chờ: ") + p.jobs : Tr.t("Idle", "Sẵn sàng");
    }

    SHero {
        code: 0xF042A; tint: "#8e8e93"
        title: Tr.t("Printers & Scanners", "Máy in & Máy quét")
        text: Tr.t("Printers set up with CUPS. Network printers are usually found automatically.",
                   "Máy in dùng CUPS. Máy in mạng thường được tìm thấy tự động.")
    }
    SGroup {
        visible: root.printers.length > 0
        title: Tr.t("Default printer", "Máy in mặc định")
        SRow {
            title: Tr.t("Default printer", "Máy in mặc định")
            SSelect {
                implicitWidth: 230
                options: root.printers.map(p => ({ value: p.name, label: p.name.replace(/_/g, " ") }))
                value: root.def
                placeholder: Tr.t("Last printer used", "Máy in dùng gần nhất")
                onPicked: v => { root.def = v; root.run(["lpoptions", "-d", v], "") }
            }
        }
    }
    SGroup {
        title: Tr.t("Printers", "Máy in")
        footer: root.msg !== "" ? root.msg
              : !root.cups ? Tr.t("The printing service (CUPS) is not running: sudo systemctl enable --now cups",
                                  "Dịch vụ in (CUPS) chưa chạy: sudo systemctl enable --now cups") : ""
        SRow {
            visible: root.printers.length === 0
            title: Tr.t("No printers", "Chưa có máy in")
        }
        Repeater {
            model: root.printers
            SRow {
                required property var modelData
                iconCode: 0xF042A; iconTint: modelData.name === root.def ? "#0a84ff" : "#8e8e93"
                title: modelData.name.replace(/_/g, " ") + (modelData.name === root.def ? Tr.t(" (default)", " (mặc định)") : "")
                subtitle: root.stateText(modelData)
                SButton {
                    text: Tr.t("Print Test Page", "In trang thử")
                    onClicked: root.run(["lp", "-d", modelData.name, "/usr/share/cups/data/testprint"],
                                        Tr.t("Test page sent to ", "Đã gửi trang thử tới ") + modelData.name)
                }
                SButton {
                    visible: modelData.jobs > 0
                    text: Tr.t("Clear Queue", "Xoá hàng đợi")
                    onClicked: root.run(["cancel", "-a", modelData.name], Tr.t("Queue cleared", "Đã xoá hàng đợi"))
                }
            }
        }
    }
    Row {
        anchors.right: parent.right
        spacing: 8
        SButton { text: Tr.t("Add Printer…", "Thêm máy in…"); onClicked: Qt.openUrlExternally("http://localhost:631/admin") }
        SButton { text: Tr.t("Print Queue…", "Hàng đợi in…"); onClicked: Qt.openUrlExternally("http://localhost:631/jobs") }
    }
}
