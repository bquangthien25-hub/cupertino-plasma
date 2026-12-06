import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// System Settings → Màn hình
Column {
    id: root
    spacing: 22
    SGroup {
        visible: SysInfo.brightness >= 0
        title: Tr.t("Brightness", "Độ sáng")
        SRow {
            title: Tr.t("Brightness", "Độ sáng")
            MacSlider {
                implicitWidth: 280
                iconCode: 0xF00DF
                value: SysInfo.brightness / 100
                onMoved: v => SysInfo.setBrightness(Math.round(v * 100))
            }
        }
    }
    Repeater {
        model: Hyprland.monitors.values
        SGroup {
            required property var modelData
            readonly property var ipc: modelData.lastIpcObject || ({})
            title: (ipc.make || "") + " " + (ipc.model || modelData.name)
            SRow { iconCode: 0xF0379; iconTint: "#0a84ff"; title: modelData.name; subtitle: ipc.description || "" }
            SRow { title: Tr.t("Resolution", "Độ phân giải")
                   Text { textFormat: Text.PlainText; text: (ipc.width || modelData.width) + " × " + (ipc.height || modelData.height); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
            SRow { title: Tr.t("Refresh rate", "Tần số quét")
                   Text { textFormat: Text.PlainText; text: ipc.refreshRate ? Math.round(ipc.refreshRate) + " Hz" : "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
            SRow { title: Tr.t("Scale", "Tỉ lệ")
                   Text { textFormat: Text.PlainText; text: (ipc.scale || modelData.scale) + "×"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        }
    }
    SGroup {
        footer: Tr.t("Resolution, scale and arrangement are set in hypr/conf/monitors.lua.", "Độ phân giải, tỉ lệ và vị trí màn hình đặt trong hypr/conf/monitors.lua.")
        SRow { title: Tr.t("Night Light & arrangement…", "Ánh sáng đêm & sắp xếp…"); clickable: true
               onClicked: Quickshell.execDetached([SysInfo.scripts + "/settings.sh", "display"]) }
    }
}
