import QtQuick
import QtQuick.Controls
import Quickshell
import qs
import qs.components
import qs.services

// Bảng "Chi tiết…" của một mạng Wi-Fi (như System Settings › Wi-Fi › Details… trên macOS):
// Wi-Fi (tự kết nối, Chế độ dữ liệu thấp, địa chỉ Wi-Fi riêng) · TCP/IP · DNS · Proxy · Phần cứng.
// Mọi thay đổi chỉ áp dụng khi bấm OK (nmcli con modify, rồi kết nối lại nếu đang dùng).
// Dùng chung cho kết nối có dây / VPN (Cài đặt → Mạng → bấm một kết nối): mục đầu thành "Chung",
// bỏ các dòng chỉ Wi-Fi mới có; MTU / địa chỉ MAC theo đúng loại kết nối.
Item {
    id: root
    anchors.fill: parent
    readonly property string net: ShellState.settingsSheetArg
    readonly property var d: Wifi.detail
    readonly property bool ready: !Wifi.detailLoading && Wifi.detailsFor === net && d["connection.id"] !== undefined
    readonly property bool active: d["GENERAL.STATE"] === "activated"
    readonly property string ctype: d["connection.type"] || ""
    readonly property bool isWifi: ctype === "802-11-wireless"
    readonly property int glyph: isWifi || !ready ? 0xF05A9 : ctype === "vpn" || ctype === "wireguard" ? 0xF0582 : ctype === "802-3-ethernet" ? 0xF0200 : 0xF059F
    readonly property string devKey: isWifi ? "802-11-wireless" : ctype === "802-3-ethernet" ? "802-3-ethernet" : ""
    readonly property string mtuKey: devKey !== "" ? devKey + ".mtu" : ctype === "wireguard" ? "wireguard.mtu" : ""
    property string tab: "wifi"
    Connections { target: ShellState; function onSettingsSheetTabRequested(t) { root.tab = t } }
    property bool confirmForget: false

    Component.onCompleted: Wifi.loadDetails(net)
    onNetChanged: if (net !== "") Wifi.loadDetails(net)

    // ── Trạng thái form (khởi tạo từ nmcli) ──
    property var init: ({})
    property bool autoJoin: true
    property bool lowData: false
    property string macMode: "off"          // off | fixed | rotating
    property string v4: "auto"              // auto | manual
    property string ip: ""
    property string mask: ""
    property string router: ""
    property string v6: "auto"              // auto | link-local | off
    property string dns: ""                 // "1.1.1.1, 8.8.8.8"
    property string search: ""
    property string pac: ""
    property bool mtuAuto: true
    property string mtu: "1500"

    function prefixToMask(p) {
        const m = p === 0 ? 0 : (0xffffffff << (32 - p)) >>> 0;
        return [m >>> 24, (m >>> 16) & 255, (m >>> 8) & 255, m & 255].join(".");
    }
    function maskToPrefix(m) {
        if (!ipOk(m)) return -1;
        const n = m.split(".").reduce((a, o) => (a * 256) + parseInt(o), 0) >>> 0;
        let p = 0;
        while (p < 32 && (n & (0x80000000 >>> p))) p++;
        return ((p === 0 ? 0 : (0xffffffff << (32 - p)) >>> 0) === n) ? p : -1;
    }
    function ipOk(s) { return /^(25[0-5]|2[0-4]\d|1?\d?\d)(\.(25[0-5]|2[0-4]\d|1?\d?\d)){3}$/.test(s) }
    function dnsList(s) { return s.split(/[\s,]+/).filter(x => x !== "") }
    function multi(prefix) {   // IP4.DNS[1], IP4.DNS[2]… → mảng
        const out = [];
        for (let i = 1; i < 16; i++) { const v = d[prefix + "[" + i + "]"]; if (v === undefined) break; out.push(v); }
        return out;
    }

    function loadForm() {
        const addr = (d["ipv4.method"] === "manual" ? (d["ipv4.addresses"] || "").split(",")[0] : (d["IP4.ADDRESS[1]"] || "")).trim();
        const cm = devKey !== "" ? (d[devKey + ".cloned-mac-address"] || "") : "";
        const v6m = d["ipv6.method"] || "auto";
        const mtuV = mtuKey !== "" ? (d[mtuKey] || "auto") : "auto";
        const f = {
            autoJoin: d["connection.autoconnect"] !== "no",
            lowData: d["connection.metered"] === "yes",
            macMode: cm === "random" ? "rotating" : cm === "stable" ? "fixed" : "off",
            v4: d["ipv4.method"] === "manual" ? "manual" : "auto",
            ip: addr.split("/")[0] || "",
            mask: addr.includes("/") ? prefixToMask(parseInt(addr.split("/")[1])) : "",
            router: (d["ipv4.method"] === "manual" ? d["ipv4.gateway"] : d["IP4.GATEWAY"]) || "",
            v6: v6m === "link-local" ? "link-local" : (v6m === "disabled" || v6m === "ignore") ? "off" : "auto",
            dns: (d["ipv4.dns"] || "").split(",").filter(x => x).join(", "),
            search: (d["ipv4.dns-search"] || "").split(",").filter(x => x).join(", "),
            pac: d["proxy.method"] === "auto" ? (d["proxy.pac-url"] || "") : "",
            mtuAuto: mtuV === "auto" || mtuV === "0",
            mtu: (mtuV === "auto" || mtuV === "0") ? "1500" : mtuV
        };
        for (const k in f) root[k] = f[k];
        init = f;
    }
    onReadyChanged: if (ready) loadForm()

    readonly property bool manualOk: v4 !== "manual" || (ipOk(ip) && maskToPrefix(mask) > 0 && (router === "" || ipOk(router)))
    readonly property bool dnsOk: dnsList(dns).every(x => ipOk(x) || /^[0-9a-fA-F:]+$/.test(x))
    readonly property bool mtuOk: mtuAuto || (/^\d+$/.test(mtu) && +mtu >= 576 && +mtu <= 9000)
    readonly property bool valid: manualOk && dnsOk && mtuOk

    function buildArgs() {
        const a = [];
        const ch = k => root[k] !== init[k];
        if (ch("autoJoin")) a.push("connection.autoconnect", autoJoin ? "yes" : "no");
        if (ch("lowData")) a.push("connection.metered", lowData ? "yes" : "unknown");
        if (ch("macMode") && devKey !== "") a.push(devKey + ".cloned-mac-address", macMode === "rotating" ? "random" : macMode === "fixed" ? "stable" : "permanent");
        if (ch("v4") || ch("ip") || ch("mask") || ch("router")) {
            if (v4 === "manual")
                a.push("ipv4.method", "manual", "ipv4.addresses", ip + "/" + maskToPrefix(mask), "ipv4.gateway", router);
            else
                a.push("ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", "");
        }
        if (ch("v6")) a.push("ipv6.method", v6 === "off" ? "disabled" : v6);
        if (ch("dns")) { const l = dnsList(dns); a.push("ipv4.dns", l.join(","), "ipv4.ignore-auto-dns", l.length ? "yes" : "no"); }
        if (ch("search")) a.push("ipv4.dns-search", dnsList(search).join(","));
        if (ch("pac")) a.push("proxy.method", pac !== "" ? "auto" : "none", "proxy.pac-url", pac);
        if ((ch("mtuAuto") || ch("mtu")) && mtuKey !== "") a.push(mtuKey, mtuAuto ? "auto" : mtu);
        return a;
    }
    function ok() {
        const a = buildArgs();
        if (a.length === 0) { ShellState.closeSheet(); return; }
        Wifi.apply(net, a);
    }
    Connections {
        target: Wifi
        function onApplyFinished(success, err) { if (success) ShellState.closeSheet() }
    }
    Shortcut { sequence: "Escape"; onActivated: root.confirmForget ? root.confirmForget = false : ShellState.closeSheet() }

    // ── Nền mờ phủ cửa sổ ──
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel => wheel.accepted = true }
    }

    Rectangle {
        id: panel
        width: Math.min(parent.width - 60, 660)
        height: Math.min(parent.height - 60, 520)
        anchors.centerIn: parent
        radius: 12
        color: Theme.sheetBg
        border.width: 1
        border.color: Theme.fg(0.12)
        clip: true
        scale: 0.96
        opacity: 0
        Component.onCompleted: { scale = 1; opacity = 1 }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        Behavior on opacity { NumberAnimation { duration: 120 } }

        // Thanh bên: tên mạng + các mục
        Rectangle {
            id: side
            width: 178
            anchors { top: parent.top; bottom: bottomBar.top; left: parent.left }
            color: Theme.fg(0.03)
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.hairline }
            Column {
                x: 10; y: 14
                width: parent.width - 20
                spacing: 2
                Row {
                    spacing: 8
                    leftPadding: 4
                    bottomPadding: 12
                    SIcon { code: root.glyph; tint: "#0a84ff"; size: 26 }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { textFormat: Text.PlainText; text: root.net; color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold; width: 118; elide: Text.ElideRight }
                        Text {
                            textFormat: Text.PlainText
                            text: root.active ? Tr.t("Connected", "Đã kết nối") : Tr.t("Not connected", "Chưa kết nối")
                            color: root.active ? Theme.green : Theme.textDim
                            font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                }
                Repeater {
                    model: [
                        { id: "wifi", label: root.isWifi || !root.ready ? "Wi-Fi" : Tr.t("General", "Chung") },
                        { id: "tcpip", label: "TCP/IP" },
                        { id: "dns", label: "DNS" },
                        { id: "proxies", label: Tr.t("Proxies", "Proxy") },
                        { id: "hardware", label: Tr.t("Hardware", "Phần cứng") }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: parent.width; height: 28; radius: 6
                        color: root.tab === modelData.id ? Theme.accent : (tm.containsMouse ? Theme.fg(0.06) : "transparent")
                        Text {
                            textFormat: Text.PlainText
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label; color: Theme.text
                            font.family: Theme.font; font.pixelSize: 13
                        }
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: root.tab = modelData.id }
                    }
                }
            }
        }

        // Nội dung
        Flickable {
            id: body
            anchors { top: parent.top; bottom: bottomBar.top; left: side.right; right: parent.right }
            contentHeight: form.implicitHeight + 40
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }

            Text {
                textFormat: Text.PlainText
                visible: !root.ready
                anchors.centerIn: parent
                text: Tr.t("Loading…", "Đang tải…"); color: Theme.textDim
                font.family: Theme.font; font.pixelSize: 13
            }

            Column {
                id: form
                visible: root.ready
                x: 20; y: 20
                width: body.width - 40
                spacing: 18

                // ── Wi-Fi ──
                Column {
                    visible: root.tab === "wifi"
                    width: parent.width; spacing: 18
                    SGroup {
                        footer: Tr.t("Low Data Mode helps reduce data usage: apps and updates treat this network as metered.",
                                     "Chế độ dữ liệu thấp giúp giảm dung lượng sử dụng: app và cập nhật coi mạng này là mạng tính phí.")
                        SRow {
                            title: root.isWifi ? Tr.t("Automatically join this network", "Tự động kết nối mạng này")
                                               : Tr.t("Connect automatically", "Tự động kết nối")
                            MacSwitch { checked: root.autoJoin; onToggled: v => root.autoJoin = v }
                        }
                        SRow {
                            title: Tr.t("Low Data Mode", "Chế độ dữ liệu thấp")
                            MacSwitch { checked: root.lowData; onToggled: v => root.lowData = v }
                        }
                    }
                    SGroup {
                        visible: root.devKey !== ""
                        footer: root.isWifi ? Tr.t("Using a private address helps reduce tracking of your computer across different Wi-Fi networks.",
                                                   "Dùng địa chỉ riêng giúp hạn chế việc theo dõi máy tính của bạn qua các mạng Wi-Fi khác nhau.")
                                            : Tr.t("A private address hides this computer's hardware address on the network.",
                                                   "Địa chỉ riêng giấu địa chỉ phần cứng thật của máy trên mạng.")
                        SRow {
                            title: root.isWifi ? Tr.t("Private Wi-Fi address", "Địa chỉ Wi-Fi riêng") : Tr.t("Private address", "Địa chỉ MAC riêng")
                            SSegmented {
                                value: root.macMode
                                options: [
                                    { value: "off", label: Tr.t("Off", "Tắt") },
                                    { value: "fixed", label: Tr.t("Fixed", "Cố định") },
                                    { value: "rotating", label: Tr.t("Rotating", "Luân phiên") }
                                ]
                                onPicked: v => root.macMode = v
                            }
                        }
                    }
                }

                // ── TCP/IP ──
                Column {
                    visible: root.tab === "tcpip"
                    width: parent.width; spacing: 18
                    SGroup {
                        SRow {
                            title: Tr.t("Configure IPv4", "Cấu hình IPv4")
                            SSegmented {
                                value: root.v4
                                options: [ { value: "auto", label: Tr.t("Using DHCP", "Dùng DHCP") },
                                           { value: "manual", label: Tr.t("Manually", "Thủ công") } ]
                                onPicked: v => {
                                    root.v4 = v;
                                    if (v === "manual" && root.mask === "") root.mask = "255.255.255.0";
                                }
                            }
                        }
                        SRow {
                            title: Tr.t("IP address", "Địa chỉ IP")
                            Text { textFormat: Text.PlainText; visible: root.v4 !== "manual"; text: root.ip || "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                            STextField {
                                visible: root.v4 === "manual"; implicitWidth: 170; text: root.ip; placeholder: "192.168.1.20"
                                border.color: root.ip === "" || root.ipOk(root.ip) ? Theme.fg(0.12) : Theme.red
                                onTextChanged: root.ip = text.trim()
                            }
                        }
                        SRow {
                            title: Tr.t("Subnet mask", "Mặt nạ mạng con")
                            Text { textFormat: Text.PlainText; visible: root.v4 !== "manual"; text: root.mask || "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                            STextField {
                                visible: root.v4 === "manual"; implicitWidth: 170; text: root.mask; placeholder: "255.255.255.0"
                                border.color: root.mask === "" || root.maskToPrefix(root.mask) > 0 ? Theme.fg(0.12) : Theme.red
                                onTextChanged: root.mask = text.trim()
                            }
                        }
                        SRow {
                            title: Tr.t("Router", "Bộ định tuyến")
                            Text { textFormat: Text.PlainText; visible: root.v4 !== "manual"; text: root.router || "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                            STextField {
                                visible: root.v4 === "manual"; implicitWidth: 170; text: root.router; placeholder: "192.168.1.1"
                                border.color: root.router === "" || root.ipOk(root.router) ? Theme.fg(0.12) : Theme.red
                                onTextChanged: root.router = text.trim()
                            }
                        }
                        SRow {
                            visible: root.v4 === "auto" && root.active
                            title: ""
                            SButton { text: Tr.t("Renew DHCP Lease", "Gia hạn DHCP"); onClicked: Wifi.renewLease(root.net) }
                        }
                    }
                    SGroup {
                        SRow {
                            title: Tr.t("Configure IPv6", "Cấu hình IPv6")
                            SSegmented {
                                value: root.v6
                                options: [ { value: "auto", label: Tr.t("Automatically", "Tự động") },
                                           { value: "link-local", label: Tr.t("Link-local only", "Chỉ link-local") },
                                           { value: "off", label: Tr.t("Off", "Tắt") } ]
                                onPicked: v => root.v6 = v
                            }
                        }
                        Repeater {
                            model: root.multi("IP6.ADDRESS").filter(a => !a.startsWith("fe80")).slice(0, 3)
                            SRow {
                                required property var modelData
                                required property int index
                                title: index === 0 ? Tr.t("IPv6 address", "Địa chỉ IPv6") : ""
                                Text { textFormat: Text.PlainText; text: modelData.split("/")[0]; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                    }
                }

                // ── DNS ──
                Column {
                    visible: root.tab === "dns"
                    width: parent.width; spacing: 18
                    SGroup {
                        title: Tr.t("DNS Servers", "Máy chủ DNS")
                        footer: root.dns === ""
                            ? Tr.t("Using the servers provided by the network: ", "Đang dùng máy chủ của mạng: ") + (root.multi("IP4.DNS").join(", ") || "—")
                            : Tr.t("Separate multiple servers with commas. Leave empty to use the network's servers.",
                                   "Ngăn cách nhiều máy chủ bằng dấu phẩy. Để trống để dùng máy chủ của mạng.")
                        SRow {
                            title: Tr.t("Servers", "Máy chủ")
                            STextField {
                                implicitWidth: 260; text: root.dns; placeholder: root.multi("IP4.DNS").join(", ") || "1.1.1.1, 8.8.8.8"
                                border.color: root.dnsOk ? Theme.fg(0.12) : Theme.red
                                onTextChanged: root.dns = text
                            }
                        }
                        SRow {
                            title: Tr.t("Quick pick", "Chọn nhanh")
                            SButton { text: "Cloudflare"; onClicked: root.dns = "1.1.1.1, 1.0.0.1" }
                            SButton { text: "Google"; onClicked: root.dns = "8.8.8.8, 8.8.4.4" }
                            SButton { text: Tr.t("Automatic", "Tự động"); onClicked: root.dns = "" }
                        }
                    }
                    SGroup {
                        title: Tr.t("Search Domains", "Miền tìm kiếm")
                        SRow {
                            title: Tr.t("Domains", "Miền")
                            STextField { implicitWidth: 260; text: root.search; placeholder: "example.com"; onTextChanged: root.search = text }
                        }
                    }
                }

                // ── Proxy ──
                Column {
                    visible: root.tab === "proxies"
                    width: parent.width; spacing: 18
                    SGroup {
                        footer: Tr.t("Enter the address of a proxy auto-configuration (PAC) file, or leave empty to connect directly.",
                                     "Nhập địa chỉ tệp cấu hình proxy tự động (PAC), hoặc để trống để kết nối trực tiếp.")
                        SRow {
                            title: Tr.t("Automatic proxy configuration", "Cấu hình proxy tự động")
                            MacSwitch { checked: root.pac !== "" || pacField.activeFocus; onToggled: v => { if (!v) root.pac = ""; else pacField.focusInput() } }
                        }
                        SRow {
                            title: "URL"
                            STextField { id: pacField; implicitWidth: 280; text: root.pac; placeholder: "http://wpad/wpad.dat"; onTextChanged: root.pac = text.trim() }
                        }
                    }
                }

                // ── Phần cứng ──
                Column {
                    visible: root.tab === "hardware"
                    width: parent.width; spacing: 18
                    SGroup {
                        SRow {
                            title: Tr.t("MAC address", "Địa chỉ MAC")
                            Text { textFormat: Text.PlainText; text: root.d["GENERAL.HWADDR"] || "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        }
                        SRow {
                            title: Tr.t("Interface", "Giao diện")
                            Text { textFormat: Text.PlainText; text: root.d["GENERAL.DEVICE"] || "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        }
                        SRow {
                            visible: root.isWifi
                            title: Tr.t("Security", "Bảo mật")
                            Text {
                                textFormat: Text.PlainText
                                readonly property string k: root.d["802-11-wireless-security.key-mgmt"] || ""
                                text: k === "" ? Tr.t("None", "Không") : k === "sae" ? "WPA3 Personal" : k === "wpa-psk" ? "WPA2/WPA3 Personal" : k === "wpa-eap" ? "WPA2 Enterprise" : k
                                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                    SGroup {
                        visible: root.mtuKey !== ""
                        SRow {
                            title: "MTU"
                            SSegmented {
                                value: root.mtuAuto ? "auto" : "custom"
                                options: [ { value: "auto", label: Tr.t("Automatic", "Tự động") }, { value: "custom", label: Tr.t("Custom", "Tuỳ chỉnh") } ]
                                onPicked: v => root.mtuAuto = v === "auto"
                            }
                            STextField {
                                visible: !root.mtuAuto; implicitWidth: 70; text: root.mtu
                                border.color: root.mtuOk ? Theme.fg(0.12) : Theme.red
                                onTextChanged: root.mtu = text.trim()
                            }
                        }
                    }
                }
            }
        }

        // ── Thanh nút dưới ──
        Rectangle {
            id: bottomBar
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 52
            color: Theme.fg(0.03)
            Rectangle { width: parent.width; height: 1; color: Theme.hairline }
            SButton {
                visible: root.ready && (!root.isWifi || Wifi.known.includes(root.net))
                x: 16; anchors.verticalCenter: parent.verticalCenter
                text: root.isWifi ? Tr.t("Forget This Network…", "Quên mạng này…") : Tr.t("Delete Connection…", "Xoá kết nối…")
                onClicked: root.confirmForget = true
            }
            Text {
                textFormat: Text.PlainText
                anchors { left: parent.left; leftMargin: 200; right: btns.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                visible: text !== ""
                text: Wifi.applying ? Tr.t("Applying…", "Đang áp dụng…") : (Wifi.lastError !== "" ? Wifi.lastError : (!root.valid ? Tr.t("Check the highlighted fields", "Kiểm tra các ô tô đỏ") : ""))
                color: Wifi.lastError !== "" || !root.valid ? Theme.red : Theme.textDim
                elide: Text.ElideRight; horizontalAlignment: Text.AlignRight
                font.family: Theme.font; font.pixelSize: 11
            }
            Row {
                id: btns
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 8
                SButton { text: Tr.t("Cancel", "Huỷ"); implicitWidth: 76; onClicked: ShellState.closeSheet() }
                SButton { text: "OK"; primary: true; implicitWidth: 76; enabled: root.ready && root.valid && !Wifi.applying; onClicked: root.ok() }
            }
        }

        // ── Xác nhận "Quên mạng" ──
        Rectangle {
            visible: root.confirmForget
            anchors.fill: parent
            color: Theme.scrim
            MouseArea { anchors.fill: parent; onClicked: root.confirmForget = false }
            Rectangle {
                anchors.centerIn: parent
                width: 300; height: col.implicitHeight + 36; radius: 12
                color: Theme.alertBg; border.width: 1; border.color: Theme.fg(0.14)
                MouseArea { anchors.fill: parent }
                Column {
                    id: col
                    x: 18; y: 18; width: parent.width - 36; spacing: 10
                    SIcon { code: root.glyph; tint: "#0a84ff"; size: 40; anchors.horizontalCenter: parent.horizontalCenter }
                    Text {
                        textFormat: Text.PlainText
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                        text: (root.isWifi ? Tr.t("Forget Wi-Fi network “", "Quên mạng Wi-Fi “") : Tr.t("Delete connection “", "Xoá kết nối “")) + root.net + "”?"
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                    }
                    Text {
                        textFormat: Text.PlainText
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                        text: root.isWifi ? Tr.t("This computer will no longer join this network automatically, and its password will be removed.",
                                                 "Máy sẽ không tự kết nối mạng này nữa và mật khẩu đã lưu sẽ bị xoá.")
                                          : Tr.t("Its settings, keys and passwords will be removed from this computer.",
                                                 "Cấu hình, khoá và mật khẩu của kết nối sẽ bị xoá khỏi máy.")
                        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8; topPadding: 4
                        SButton { text: Tr.t("Cancel", "Huỷ"); implicitWidth: 110; onClicked: root.confirmForget = false }
                        SButton {
                            text: root.isWifi ? Tr.t("Forget", "Quên") : Tr.t("Delete", "Xoá"); primary: true; implicitWidth: 110
                            onClicked: { Wifi.forget(root.net); root.confirmForget = false; ShellState.closeSheet() }
                        }
                    }
                }
            }
        }
    }
}
