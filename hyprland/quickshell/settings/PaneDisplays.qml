import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// System Settings → Màn hình: độ sáng, độ phân giải + tần số quét, tỉ lệ, Night Shift.
// Ghi system.conf; Hyprland đổi chế độ màn hình ngay (hypr/conf/user.lua).
Column {
    id: root
    spacing: 22
    Component.onCompleted: Hyprland.refreshMonitors()
    // sau khi đổi chế độ: đọc lại thông số thật từ Hyprland
    Timer { id: refresh; interval: 600; onTriggered: Hyprland.refreshMonitors() }
    Connections { target: SystemConf; function onValuesChanged() { refresh.restart() } }

    property bool hasSunset: false
    Process {
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.hasSunset = code === 0
    }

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
            id: mon
            required property var modelData
            readonly property var ipc: modelData.lastIpcObject || ({})
            readonly property string name: modelData.name
            readonly property string key: "monitor." + name
            // "1920x1080@60.00Hz" → "1920x1080@60.00" (dạng Hyprland nhận), bỏ trùng, cao → thấp
            readonly property var modes: {
                const seen = {}, out = [];
                for (const m of (ipc.availableModes || [])) {
                    const v = m.replace(/Hz$/, "");
                    const g = /^(\d+)x(\d+)@([\d.]+)$/.exec(v);
                    if (!g || seen[v]) continue;
                    seen[v] = true;
                    out.push({ value: v, w: +g[1], h: +g[2], r: +g[3],
                               label: g[1] + " × " + g[2] + "  ·  " + Math.round(+g[3]) + " Hz" });
                }
                out.sort((a, b) => b.w * b.h - a.w * a.h || b.r - a.r);
                return [{ value: "preferred", label: Tr.t("Default for display", "Mặc định của màn hình") },
                        { value: "highrr", label: Tr.t("Highest refresh rate", "Tần số quét cao nhất") },
                        { value: "highres", label: Tr.t("Highest resolution", "Độ phân giải cao nhất") }].concat(out);
            }
            title: ((ipc.make || "") + " " + (ipc.model || "")).trim() || name
            footer: Tr.t("Now: ", "Hiện tại: ") + (ipc.width || modelData.width) + " × " + (ipc.height || modelData.height)
                    + (ipc.refreshRate ? " · " + Math.round(ipc.refreshRate) + " Hz" : "")
                    + " · " + Tr.t("scale ", "tỉ lệ ") + (ipc.scale || modelData.scale) + "×"
            SRow { iconCode: 0xF0379; iconTint: "#0a84ff"; title: mon.name; subtitle: ipc.description || "" }
            SRow {
                title: Tr.t("Resolution & refresh rate", "Độ phân giải & tần số quét")
                SSelect {
                    implicitWidth: 230
                    options: mon.modes
                    value: SystemConf.get(mon.key + ".mode", "preferred")
                    onPicked: v => v === "preferred" ? SystemConf.unset(mon.key + ".mode") : SystemConf.set(mon.key + ".mode", v)
                }
            }
            SRow {
                title: Tr.t("Scale", "Tỉ lệ")
                subtitle: Tr.t("Larger text and controls", "Chữ và nút to hơn")
                SSelect {
                    options: [
                        { value: "auto", label: Tr.t("Automatic", "Tự động") },
                        { value: "1", label: "100%" }, { value: "1.25", label: "125%" }, { value: "1.5", label: "150%" },
                        { value: "1.75", label: "175%" }, { value: "2", label: "200%" }
                    ]
                    value: SystemConf.get(mon.key + ".scale", "auto")
                    onPicked: v => v === "auto" ? SystemConf.unset(mon.key + ".scale") : SystemConf.set(mon.key + ".scale", v)
                }
            }
        }
    }
    SGroup {
        visible: root.hasSunset
        title: "Night Shift"
        footer: Tr.t("Warmer colours are easier on the eyes at night.", "Màu ấm hơn dễ chịu cho mắt vào ban đêm.")
        SRow {
            title: Tr.t("Turn on Night Shift", "Bật Night Shift")
            MacSwitch {
                checked: SystemConf.getBool("night.enabled", false)
                onToggled: v => SystemConf.set("night.enabled", v ? 1 : 0)
            }
        }
        SRow {
            title: Tr.t("Colour temperature", "Nhiệt độ màu")
            subtitle: Math.round(SystemConf.getNum("night.temperature", 4500)) + " K"
            MacSlider {
                implicitWidth: 240
                // trái = ấm (2500 K), phải = lạnh hơn (6500 K)
                value: (SystemConf.getNum("night.temperature", 4500) - 2500) / 4000
                onMoved: v => {
                    SystemConf.setSoon("night.temperature", Math.round((2500 + v * 4000) / 100) * 100);
                    if (!SystemConf.getBool("night.enabled", false)) SystemConf.setSoon("night.enabled", 1);
                }
            }
        }
    }
    Text {
        visible: !root.hasSunset
        width: parent.width
        leftPadding: 4
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        text: Tr.t("Night Shift needs the hyprsunset package (sudo dnf install hyprsunset).",
                   "Night Shift cần gói hyprsunset (sudo dnf install hyprsunset).")
        color: Theme.textDim
        font.family: Theme.font; font.pixelSize: 11
    }
}
