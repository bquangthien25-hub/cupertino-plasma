import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Máy in & Máy quét: máy in của CUPS (lpstat), máy in mặc định (lpoptions),
// in trang thử, xoá hàng đợi, hàng đợi in từng lệnh. Thêm máy in: tìm máy in (lpinfo) hoặc nhập địa chỉ IP
// rồi thêm bằng lpadmin -m everywhere (in không cần driver, IPP Everywhere) — không cần GNOME/KDE hay web CUPS.
Column {
    id: root
    spacing: 22

    property var printers: []      // [{ name, state, jobs }]
    property string def: ""
    property bool cups: true
    property string msg: ""

    function refresh() { if (!list.running) list.running = true; if (!jobsProc.running) jobsProc.running = true }

    // ── Hàng đợi in: lpstat -o → [{ id, printer, user, size }] ──
    property var jobs: []
    Process {
        id: jobsProc
        command: ["lpstat", "-o"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: root.jobs = text.split("\n").filter(l => l.trim() !== "").map(l => {
                const f = l.trim().split(/\s+/);
                return { id: f[0], printer: f[0].replace(/-\d+$/, ""), user: f[1] || "", size: parseInt(f[2]) || 0 };
            })
        }
    }

    // ── Thêm máy in ──
    property bool adding: false
    property var found: []          // [{ uri, info, model, cls }]
    property string addHost: ""
    property string addMsg: ""
    Process {
        id: discover
        command: ["lpinfo", "-l", "-v", "--timeout", "8"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []; let cur = null;
                for (const l of text.split("\n")) {
                    let m = l.match(/^Device: uri = (.*)$/);
                    if (m) { cur = { uri: m[1].trim(), info: "", model: "", cls: "" }; out.push(cur); continue; }
                    m = l.match(/^\s+(\w[\w-]*) = (.*)$/);
                    if (m && cur) { if (m[1] === "info") cur.info = m[2]; if (m[1] === "make-and-model") cur.model = m[2]; if (m[1] === "class") cur.cls = m[2]; }
                }
                const have = root.printerUris;
                // chỉ thiết bị thật (có "://"), bỏ máy in ảo / máy đã thêm
                root.found = out.filter(d => d.uri.includes("://") && !/^(cups-brf|beh|cups-pdf)/.test(d.uri) && !have.includes(d.uri));
            }
        }
    }
    property var printerUris: []
    Process {
        id: urisProc
        command: ["lpstat", "-v"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root.printerUris = text.split("\n").map(l => (l.match(/: (\S+)$/) || [])[1]).filter(x => x) }
    }
    function startAdd() { adding = true; addMsg = ""; found = []; urisProc.running = true; discover.running = true }
    function queueName(s) { return (s || "Printer").replace(/[^A-Za-z0-9_-]+/g, "_").replace(/^_+|_+$/g, "").slice(0, 60) || "Printer" }
    Process {
        id: addProc
        property string pname: ""
        stderr: StdioCollector { id: addErr }
        onExited: code => {
            if (code === 0) { root.adding = false; root.msg = Tr.t("Added ", "Đã thêm ") + addProc.pname.replace(/_/g, " "); clearMsg.restart() }
            else if (code !== 126 && code !== 127)
                root.addMsg = addErr.text.trim().split("\n").pop() || Tr.t("Couldn't add this printer. It may need a driver from the manufacturer.",
                                                                           "Không thêm được máy in này. Có thể cần driver của hãng.");
            root.refresh();
        }
    }
    function addPrinter(uri, name) {
        if (addProc.running) return;
        addMsg = "";
        addProc.pname = queueName(name);
        // IPP Everywhere: máy in đời mới (mạng / USB) in được không cần driver. Cần quyền quản trị → polkit.
        addProc.command = ["pkexec", "lpadmin", "-p", addProc.pname, "-E", "-v", uri, "-m", "everywhere"];
        addProc.running = true;
    }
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
    // ── Hàng đợi in ──
    SGroup {
        visible: root.jobs.length > 0
        title: Tr.t("Print Queue", "Hàng đợi in")
        Repeater {
            model: root.jobs
            SRow {
                required property var modelData
                iconCode: 0xF0219; iconTint: "#8e8e93"
                title: modelData.id
                subtitle: modelData.printer.replace(/_/g, " ") + " · " + modelData.user + (modelData.size ? " · " + Math.max(1, Math.round(modelData.size / 1024)) + " KB" : "")
                SButton { text: Tr.t("Cancel", "Huỷ"); onClicked: root.run(["cancel", modelData.id], Tr.t("Job cancelled", "Đã huỷ lệnh in")) }
            }
        }
    }

    // ── Thêm máy in ──
    SGroup {
        visible: root.adding
        title: Tr.t("Add Printer", "Thêm máy in")
        footer: root.addMsg !== "" ? root.addMsg
              : Tr.t("Works with most printers made in the last decade (driverless printing). Your password is required.",
                     "Dùng được với đa số máy in đời mới (in không cần driver). Cần nhập mật khẩu.")
        SRow {
            visible: discover.running
            title: Tr.t("Searching for printers…", "Đang tìm máy in…")
        }
        SRow {
            visible: !discover.running && root.found.length === 0
            title: Tr.t("No new printers found", "Không tìm thấy máy in mới")
            subtitle: Tr.t("Turn the printer on and connect it to this network or by USB", "Bật máy in và nối cùng mạng hoặc cắm USB")
            SButton { text: Tr.t("Search Again", "Tìm lại"); onClicked: root.startAdd() }
        }
        Repeater {
            model: root.found
            SRow {
                required property var modelData
                iconCode: 0xF042A; iconTint: "#0a84ff"
                title: modelData.info || modelData.model || modelData.uri
                subtitle: (modelData.uri.split(":")[0].toUpperCase()) + (modelData.model && modelData.model !== "Unknown" && modelData.model !== modelData.info ? " · " + modelData.model : "")
                SButton { text: addProc.running && addProc.pname === root.queueName(modelData.info || modelData.model) ? Tr.t("Adding…", "Đang thêm…") : Tr.t("Add", "Thêm")
                          enabled: !addProc.running; onClicked: root.addPrinter(modelData.uri, modelData.info || modelData.model) }
            }
        }
        SRow {
            title: Tr.t("Add by IP address", "Thêm theo địa chỉ IP")
            subtitle: "IPP"
            Row {
                spacing: 8
                STextField { implicitWidth: 160; placeholder: "192.168.1.50"; onTextChanged: root.addHost = text.trim() }
                SButton { text: Tr.t("Add", "Thêm")
                          enabled: !addProc.running && /^[A-Za-z0-9.:-]+$/.test(root.addHost)
                          onClicked: root.addPrinter("ipp://" + root.addHost + "/ipp/print", "Printer_" + root.addHost) }
            }
        }
        SRow {
            SButton { text: Tr.t("Done", "Xong"); onClicked: root.adding = false }
        }
    }
    Row {
        anchors.right: parent.right
        spacing: 8
        visible: !root.adding && root.cups
        SButton { text: Tr.t("Add Printer…", "Thêm máy in…"); onClicked: root.startAdd() }
    }
}
