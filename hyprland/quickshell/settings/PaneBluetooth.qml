import QtQuick
import Quickshell.Bluetooth
import qs
import qs.components
import qs.services

// System Settings → Bluetooth. Mở trang = quét thiết bị lân cận (tắt quét khi rời trang).
Column {
    id: root
    spacing: 22
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter ? adapter.enabled : false
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var mine: devices.filter(d => d.paired || d.connected)
    readonly property var nearby: devices.filter(d => !d.paired && !d.connected && (d.name || "") !== "")
    Component.onCompleted: if (adapter && adapter.enabled) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false
    onOnChanged: if (on && adapter) adapter.discovering = true

    function stateText(d) {
        switch (d.state) {
        case BluetoothDeviceState.Connecting: return Tr.t("Connecting…", "Đang kết nối…");
        case BluetoothDeviceState.Disconnecting: return Tr.t("Disconnecting…", "Đang ngắt…");
        case BluetoothDeviceState.Connected: return Tr.t("Connected", "Đã kết nối") + (d.batteryAvailable ? " · " + Math.round(d.battery * 100) + "%" : "");
        default: return Tr.t("Not Connected", "Chưa kết nối");
        }
    }

    SHero {
        code: 0xF00AF; tint: "#0a84ff"
        title: "Bluetooth"
        text: root.adapter ? Tr.t("This computer is discoverable as “", "Máy này hiển thị với tên “") + (root.adapter.name || "") + "” " + Tr.t("while Bluetooth Settings is open.", "khi trang Bluetooth đang mở.")
                           : Tr.t("No Bluetooth adapter found.", "Không tìm thấy bộ Bluetooth.")
    }
    SGroup {
        visible: root.adapter !== null
        SRow {
            title: "Bluetooth"
            MacSwitch { checked: root.on; onToggled: v => SysInfo.setBluetooth(root.adapter, v) }
        }
    }
    SGroup {
        visible: root.on && root.mine.length > 0
        title: Tr.t("My Devices", "Thiết bị của tôi")
        Repeater {
            model: root.mine
            SRow {
                required property var modelData
                title: modelData.name || modelData.address
                subtitle: root.stateText(modelData)
                SButton {
                    text: modelData.connected ? Tr.t("Disconnect", "Ngắt kết nối") : Tr.t("Connect", "Kết nối")
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
                SButton { text: Tr.t("Forget", "Quên"); onClicked: modelData.forget() }
            }
        }
    }
    SGroup {
        visible: root.on
        title: Tr.t("Nearby Devices", "Thiết bị lân cận")
        SRow {
            visible: root.nearby.length === 0
            title: Tr.t("Searching…", "Đang tìm…")
            titleColor: Theme.textDim
        }
        Repeater {
            model: root.nearby
            SRow {
                required property var modelData
                title: modelData.name
                subtitle: modelData.pairing ? Tr.t("Pairing…", "Đang ghép đôi…") : ""
                SButton {
                    primary: true
                    enabled: !modelData.pairing
                    text: Tr.t("Connect", "Kết nối")
                    onClicked: { modelData.trusted = true; modelData.pair() }
                }
            }
        }
    }
}
