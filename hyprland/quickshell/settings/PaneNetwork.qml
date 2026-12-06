import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Mạng: Ethernet, VPN/WireGuard và các kết nối khác của NetworkManager (nmcli).
// Wi-Fi có trang riêng. Không cần GNOME Settings.
Column {
    id: root
    spacing: 22

    property var conns: []      // [{ name, uuid, type, device, active }]
    property var devices: []    // [{ device, type, state, conn, ip }]
    property string busy: ""    // uuid đang bật/tắt
    property string error: ""
    property bool hasEditor: false
    Process { running: true; command: ["sh", "-c", "command -v nm-connection-editor"]; onExited: code => root.hasEditor = code === 0 }

    // nmcli -t: tách theo ':' nhưng bỏ qua '\:' (dấu hai chấm trong tên)
    function fields(line) {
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
    readonly property var typeNames: ({
        "802-3-ethernet": "Ethernet", "ethernet": "Ethernet", "vpn": "VPN", "wireguard": "WireGuard",
        "bridge": "Bridge", "bond": "Bond", "vlan": "VLAN", "tun": "TUN", "gsm": Tr.t("Cellular", "Di động"),
        "bluetooth": "Bluetooth", "loopback": "Loopback"
    })
    function typeName(t) { return typeNames[t] || t }
    function glyphFor(t) {
        return t === "vpn" || t === "wireguard" ? 0xF0582 : t === "802-3-ethernet" || t === "ethernet" ? 0xF0200 : 0xF059F;
    }

    function refresh() { if (!connProc.running) connProc.running = true; if (!devProc.running) devProc.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 4000; running: true; repeat: true; onTriggered: root.refresh() }

    Process {
        id: connProc
        command: ["nmcli", "-t", "-f", "NAME,UUID,TYPE,DEVICE,ACTIVE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const l of text.split("\n")) {
                    if (!l) continue;
                    const f = root.fields(l);
                    if (f.length < 5 || f[2] === "802-11-wireless" || f[2] === "loopback") continue;
                    out.push({ name: f[0], uuid: f[1], type: f[2], device: f[3], active: f[4] === "yes" });
                }
                out.sort((a, b) => (b.active - a.active) || a.name.localeCompare(b.name));
                root.conns = out;
            }
        }
    }
    Process {
        id: devProc
        command: ["sh", "-c", "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device | while IFS= read -r l; do "
                  + "d=${l%%:*}; printf '%s:%s\\n' \"$l\" \"$(nmcli -t -g IP4.ADDRESS device show \"$d\" 2>/dev/null | head -1 | sed 's/:/\\\\:/g')\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const l of text.split("\n")) {
                    if (!l) continue;
                    const f = root.fields(l);
                    if (f.length < 4 || !/^(ethernet|wireguard|tun|bridge|gsm)$/.test(f[1])) continue;
                    out.push({ device: f[0], type: f[1], state: f[2], conn: f[3], ip: f[4] || "" });
                }
                root.devices = out;
            }
        }
    }
    Process {
        id: toggle
        property string uuid: ""
        stderr: StdioCollector { onStreamFinished: if (text.trim() !== "") root.error = text.trim().split("\n").pop() }
        onExited: { root.busy = ""; root.refresh() }
    }
    function setActive(c, on) {
        if (toggle.running) return;
        error = "";
        busy = c.uuid;
        toggle.command = ["nmcli", "connection", on ? "up" : "down", "uuid", c.uuid];
        toggle.running = true;
    }
    function stateText(s) {
        if (/^connected/.test(s)) return Tr.t("Connected", "Đã kết nối");
        if (/connecting/.test(s)) return Tr.t("Connecting…", "Đang kết nối…");
        if (/unavailable/.test(s)) return Tr.t("Cable unplugged", "Chưa cắm cáp");
        if (/disconnected/.test(s)) return Tr.t("Not connected", "Chưa kết nối");
        if (/unmanaged/.test(s)) return Tr.t("Not managed", "Không quản lý");
        return s;
    }

    SHero {
        code: 0xF059F; tint: "#0a84ff"
        title: Tr.t("Network", "Mạng")
        text: Tr.t("Wired connections, VPN and other network services.", "Mạng có dây, VPN và các dịch vụ mạng khác.")
    }
    SGroup {
        visible: root.devices.length > 0
        title: Tr.t("Interfaces", "Giao diện mạng")
        Repeater {
            model: root.devices
            SRow {
                required property var modelData
                iconCode: root.glyphFor(modelData.type); iconTint: /^connected/.test(modelData.state) ? "#30d158" : "#8e8e93"
                title: root.typeName(modelData.type) + " (" + modelData.device + ")"
                subtitle: root.stateText(modelData.state) + (modelData.ip ? " · " + modelData.ip : "")
            }
        }
    }
    SGroup {
        title: Tr.t("Connections", "Kết nối")
        footer: root.error !== "" ? root.error
              : Tr.t("Wi-Fi networks are in the Wi-Fi section.", "Mạng Wi-Fi nằm ở mục Wi-Fi.")
        SRow {
            visible: root.conns.length === 0
            title: Tr.t("No wired or VPN connections", "Chưa có kết nối có dây hay VPN")
        }
        Repeater {
            model: root.conns
            SRow {
                required property var modelData
                iconCode: root.glyphFor(modelData.type); iconTint: modelData.active ? "#0a84ff" : "#8e8e93"
                title: modelData.name
                subtitle: root.typeName(modelData.type) + (modelData.active ? " · " + Tr.t("Connected", "Đã kết nối")
                                                                             + (modelData.device ? " (" + modelData.device + ")" : "") : "")
                MacSwitch {
                    checked: modelData.active
                    enabled: root.busy === ""
                    opacity: root.busy === modelData.uuid ? 0.5 : 1
                    onToggled: v => root.setActive(modelData, v)
                }
            }
        }
    }
    Row {
        anchors.right: parent.right
        spacing: 8
        visible: root.hasEditor
        // nm-connection-editor: công cụ của chính NetworkManager (không phải GNOME/KDE)
        SButton { text: Tr.t("Add VPN or Connection…", "Thêm VPN hoặc kết nối…"); onClicked: Quickshell.execDetached(["nm-connection-editor", "--create"]) }
        SButton { text: Tr.t("Advanced…", "Nâng cao…"); onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
    }
}
