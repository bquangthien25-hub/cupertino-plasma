import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Wi-Fi
Column {
    id: root
    spacing: 22
    Component.onCompleted: Wifi.users++
    Component.onDestruction: Wifi.users--

    // Mạng cần mật khẩu (bấm từ danh sách, hoặc từ menu Wi-Fi trên Menu Bar)
    property string target: ShellState.settingsWifiTarget
    onTargetChanged: if (target !== "") Qt.callLater(() => pw.focusInput())
    function join(n) {
        if (n.secure && !n.known) { ShellState.settingsWifiTarget = n.ssid; pw.text = ""; }
        else Wifi.connect(n.ssid, "");
    }
    Connections {
        target: Wifi
        function onConnectFinished(ok, ssid) {
            if (ok && ssid === root.target) ShellState.settingsWifiTarget = "";
            if (ok && root.hiddenOpen && ssid === hidSsid.text.trim()) root.hiddenOpen = false;
        }
    }

    SGroup {
        SRow {
            iconCode: 0xF05A9; iconTint: "#0a84ff"
            title: "Wi-Fi"
            MacSwitch { checked: Wifi.enabled; onToggled: v => Wifi.setEnabled(v) }
        }
        SRow {
            visible: Wifi.current !== null
            title: Wifi.current ? Wifi.current.ssid : ""
            subtitle: Tr.t("Connected", "Đã kết nối")
            Glyph { code: Wifi.current ? Wifi.glyph(Wifi.current) : 0; size: 16; anchors.verticalCenter: parent.verticalCenter }
            SButton { text: Tr.t("Details…", "Chi tiết…"); onClicked: ShellState.openSheet("wifi-details", Wifi.current.ssid) }
            SButton { text: Tr.t("Disconnect", "Ngắt kết nối"); onClicked: Wifi.disconnect() }
        }
    }

    SGroup {
        visible: root.target !== ""
        title: Tr.t("Enter the password for “", "Nhập mật khẩu cho “") + root.target + "”"
        footer: Wifi.lastError !== "" && Wifi.connecting === "" ? Wifi.lastError : ""
        SRow {
            title: Tr.t("Password", "Mật khẩu")
            STextField {
                id: pw
                password: true
                implicitWidth: 220
                onAccepted: t => { if (t !== "") Wifi.connect(root.target, t) }
            }
            SButton { text: Tr.t("Cancel", "Huỷ"); onClicked: ShellState.settingsWifiTarget = "" }
            SButton {
                primary: true
                enabled: !Wifi.busy && pw.text.length >= 8
                text: Wifi.busy ? Tr.t("Joining…", "Đang kết nối…") : Tr.t("Join", "Kết nối")
                onClicked: Wifi.connect(root.target, pw.text)
            }
        }
    }

    SGroup {
        id: knownGroup
        readonly property var nets: Wifi.networks.filter(n => n.known && !n.active)
        visible: Wifi.enabled && nets.length > 0
        title: Tr.t("Known Networks", "Mạng đã biết")
        Repeater {
            model: knownGroup.nets
            SRow {
                required property var modelData
                title: modelData.ssid
                clickable: true; chevron: false
                onClicked: Wifi.connect(modelData.ssid, "")
                Text { textFormat: Text.PlainText; visible: Wifi.connecting === modelData.ssid; text: Tr.t("Joining…", "Đang kết nối…"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                Glyph { code: Wifi.glyph(modelData); size: 16; anchors.verticalCenter: parent.verticalCenter }
                InfoButton { onClicked: ShellState.openSheet("wifi-details", modelData.ssid) }
            }
        }
    }

    SGroup {
        id: otherGroup
        readonly property var nets: Wifi.networks.filter(n => !n.known && !n.active)
        visible: Wifi.enabled
        title: Tr.t("Other Networks", "Mạng khác")
        SRow {
            visible: otherGroup.nets.length === 0
            title: Tr.t("Searching…", "Đang tìm…")
            titleColor: Theme.textDim
        }
        Repeater {
            model: otherGroup.nets
            SRow {
                required property var modelData
                title: modelData.ssid
                clickable: true; chevron: false
                onClicked: root.join(modelData)
                Text { textFormat: Text.PlainText; visible: Wifi.connecting === modelData.ssid; text: Tr.t("Joining…", "Đang kết nối…"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                Glyph { code: Wifi.glyph(modelData); size: 16; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        SRow {
            visible: !root.hiddenOpen
            title: Tr.t("Other…", "Khác…")
            subtitle: Tr.t("Join a hidden network", "Kết nối mạng ẩn")
            clickable: true
            onClicked: { root.hiddenOpen = true; Qt.callLater(() => hidSsid.focusInput()) }
        }
    }

    // Mạng ẩn (như "Other…" trên macOS)
    property bool hiddenOpen: false
    SGroup {
        visible: root.hiddenOpen
        title: Tr.t("Find and join a Wi-Fi network", "Tìm và kết nối mạng Wi-Fi")
        footer: Wifi.lastError !== "" && Wifi.connecting === "" ? Wifi.lastError
              : Tr.t("Enter the name and security type of the network you want to join.", "Nhập tên và kiểu bảo mật của mạng muốn kết nối.")
        SRow {
            title: Tr.t("Network Name", "Tên mạng")
            STextField { id: hidSsid; implicitWidth: 240 }
        }
        SRow {
            title: Tr.t("Security", "Bảo mật")
            SSegmented {
                id: hidSec
                value: "wpa"
                options: [ { value: "none", label: Tr.t("None", "Không") }, { value: "wpa", label: "WPA2/WPA3" } ]
                onPicked: v => value = v
            }
        }
        SRow {
            visible: hidSec.value === "wpa"
            title: Tr.t("Password", "Mật khẩu")
            STextField { id: hidPw; password: true; implicitWidth: 240 }
        }
        SRow {
            title: ""
            SButton { text: Tr.t("Cancel", "Huỷ"); onClicked: root.hiddenOpen = false }
            SButton {
                primary: true
                enabled: !Wifi.busy && hidSsid.text.trim() !== "" && (hidSec.value === "none" || hidPw.text.length >= 8)
                text: Wifi.busy ? Tr.t("Joining…", "Đang kết nối…") : Tr.t("Join", "Kết nối")
                onClicked: Wifi.joinHidden(hidSsid.text.trim(), hidSec.value === "wpa" ? hidPw.text : "")
            }
        }
    }
}
