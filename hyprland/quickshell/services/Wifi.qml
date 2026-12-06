pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi qua nmcli, dùng chung cho menu Wi-Fi trên Menu Bar và System Settings.
// Chỉ quét khi có nơi đang hiển thị (users > 0), để không tốn pin.
Singleton {
    id: root

    property int users: 0              // menu / trang Settings đang mở: users++ / users--
    property bool enabled: true
    property bool busy: false          // đang kết nối
    property string connecting: ""     // SSID đang kết nối
    property string lastError: ""
    // [{ ssid, signal, secure, active, known }], đang dùng trước, rồi theo cường độ sóng
    property var networks: []
    property var known: []             // tên các kết nối Wi-Fi đã lưu
    readonly property var current: networks.find(n => n.active) || null

    signal connectFinished(bool ok, string ssid)

    function refresh() { if (!listProc.running) listProc.running = true }
    function rescan() { Quickshell.execDetached(["nmcli", "dev", "wifi", "rescan"]); rescanDelay.restart() }
    function setEnabled(on) {
        enabled = on;
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        rescanDelay.restart();
    }
    function connect(ssid, password) {
        if (busy) return;
        lastError = "";
        connecting = ssid;
        busy = true;
        if (password) {
            // mật khẩu đi qua stdin của scripts/wifi-connect.sh, không nằm trên dòng lệnh
            const n = networks.find(x => x.ssid === ssid);
            const sae = n && /WPA3/.test(n.sec) && !/WPA2|WPA1/.test(n.sec);
            startWithSecret([scripts + "/wifi-connect.sh", ssid, "", sae ? "sae" : ""], password);
            return;
        }
        if (known.includes(ssid))
            connectProc.command = ["nmcli", "-w", "20", "con", "up", "id", ssid];
        else
            connectProc.command = ["nmcli", "-w", "20", "dev", "wifi", "connect", ssid];
        connectProc.running = true;
    }
    readonly property string scripts: Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts"
    property string pendingSecret: ""
    function startWithSecret(cmd, secret) {
        pendingSecret = secret;
        connectProc.command = cmd;
        connectProc.stdinEnabled = true;
        connectProc.running = true;
    }
    function disconnect() {
        if (current) Quickshell.execDetached(["nmcli", "con", "down", "id", current.ssid]);
        rescanDelay.restart();
    }
    function forget(ssid) { Quickshell.execDetached(["nmcli", "con", "delete", "id", ssid]); rescanDelay.restart() }
    // Mức sóng 1..4 → glyph Nerd Font (có ổ khoá nếu mạng có mật khẩu)
    function glyph(n) {
        const lvl = n.signal >= 75 ? 4 : n.signal >= 50 ? 3 : n.signal >= 25 ? 2 : 1;
        const open = [0xF091F, 0xF0922, 0xF0925, 0xF0928], lock = [0xF0921, 0xF0924, 0xF0927, 0xF092A];
        return (n.secure ? lock : open)[lvl - 1];
    }

    // ── Chi tiết một mạng (bảng "Chi tiết…" trong System Settings) ──
    // detail: { "connection.autoconnect": "yes", "IP4.ADDRESS[1]": "192.168.1.5/24", …,
    //           "GENERAL.HWADDR": "AA:BB:…" (của card Wi-Fi) }
    property string detailsFor: ""
    property var detail: ({})
    property bool detailLoading: false
    property bool applying: false
    signal applyFinished(bool ok, string error)
    function loadDetails(name) {
        detailsFor = name; detail = ({}); detailLoading = true;
        detProc.command = ["sh", "-c",
            'nmcli -t con show id "$1"; echo "---"; ' +
            'dev=$(nmcli -g GENERAL.DEVICES con show id "$1" 2>/dev/null | head -1); ' +
            '[ -n "$dev" ] || dev=$(nmcli -t -f DEVICE,TYPE dev | awk -F: \'$2=="wifi"{print $1; exit}\'); ' +
            '[ -n "$dev" ] && nmcli -t -f GENERAL.HWADDR,GENERAL.DEVICE dev show "$dev"', "sh", name];
        detProc.running = true;
    }
    // args: các cặp thuộc tính nmcli, vd. ["connection.autoconnect", "no", "ipv4.method", "auto"].
    // Áp dụng rồi kết nối lại nếu mạng đang dùng (như bấm OK trên macOS).
    function apply(name, args) {
        if (applying) return;
        applying = true; lastError = "";
        applyProc.command = ["bash", "-c",
            'n="$1"; shift; nmcli con modify id "$n" "$@" || exit 1; ' +
            'if [ "$(nmcli -g GENERAL.STATE con show id "$n" 2>/dev/null)" = activated ]; then nmcli -w 20 con up id "$n" >/dev/null || exit 2; fi',
            "bash", name].concat(args);
        applyProc.running = true;
    }
    function renewLease(name) { Quickshell.execDetached(["nmcli", "con", "up", "id", name]); rescanDelay.restart() }
    // Mạng ẩn (Khác…): security "" = không mật khẩu
    function joinHidden(ssid, password) {
        if (busy || ssid === "") return;
        lastError = ""; connecting = ssid; busy = true;
        if (password) { startWithSecret([scripts + "/wifi-connect.sh", ssid, "hidden", ""], password); return; }
        connectProc.command = ["nmcli", "-w", "25", "dev", "wifi", "connect", ssid, "hidden", "yes"];
        connectProc.running = true;
    }

    Process {
        id: detProc
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf(":");
                    if (i <= 0) continue;
                    d[line.slice(0, i)] = line.slice(i + 1).replace(/\\:/g, ":");
                }
                root.detail = d;
                root.detailLoading = false;
            }
        }
    }
    Process {
        id: applyProc
        stderr: StdioCollector { id: applyErr }
        onExited: code => {
            root.applying = false;
            root.lastError = code === 0 ? "" : (applyErr.text.trim().split("\n").pop() || "failed");
            root.applyFinished(code === 0, root.lastError);
            root.refresh();
        }
    }

    Timer { interval: 5000; running: root.users > 0; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { id: rescanDelay; interval: 1500; onTriggered: root.refresh() }
    onUsersChanged: if (users > 0) rescan()

    // nmcli -t: ":" trong SSID được viết thành "\:"
    function splitTerse(line) {
        const out = []; let cur = "";
        for (let i = 0; i < line.length; i++) {
            const c = line[i];
            if (c === "\\" && i + 1 < line.length) { cur += line[++i]; continue; }
            if (c === ":") { out.push(cur); cur = ""; continue; }
            cur += c;
        }
        out.push(cur);
        return out;
    }

    Process {
        id: listProc
        command: ["sh", "-c", "nmcli -t radio wifi; echo ---; nmcli -t -f NAME,TYPE con show; echo ---; nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("---\n");
                if (parts.length < 3) return;
                root.enabled = parts[0].trim() === "enabled";
                root.known = parts[1].trim().split("\n").map(l => root.splitTerse(l))
                    .filter(f => f[1] === "802-11-wireless").map(f => f[0]);
                const seen = {};
                const nets = [];
                for (const l of parts[2].trim().split("\n")) {
                    if (!l) continue;
                    const f = root.splitTerse(l);
                    const ssid = f.slice(3).join(":");
                    if (!ssid) continue;
                    const n = { ssid: ssid, signal: parseInt(f[1]) || 0, secure: f[2] !== "" && f[2] !== "--", sec: f[2] || "",
                                active: f[0] === "*", known: root.known.includes(ssid) };
                    if (seen[ssid] !== undefined) {               // cùng SSID nhiều điểm phát: giữ cái mạnh nhất
                        const o = nets[seen[ssid]];
                        if (n.active || n.signal > o.signal) nets[seen[ssid]] = Object.assign(n, { active: n.active || o.active });
                        continue;
                    }
                    seen[ssid] = nets.length; nets.push(n);
                }
                nets.sort((a, b) => (b.active - a.active) || (b.known - a.known) || (b.signal - a.signal));
                root.networks = nets;
            }
        }
    }
    Process {
        id: connectProc
        stderr: StdioCollector { id: connErr }
        onStarted: {
            if (root.pendingSecret !== "") { write(root.pendingSecret + "\n"); root.pendingSecret = ""; }
            stdinEnabled = false;     // đóng stdin
        }
        onExited: code => {
            const ssid = root.connecting;
            root.busy = false; root.connecting = "";
            root.lastError = code === 0 ? "" : (connErr.text.trim().split("\n").pop() || "failed");
            root.connectFinished(code === 0, ssid);
            root.refresh();
        }
    }
}
