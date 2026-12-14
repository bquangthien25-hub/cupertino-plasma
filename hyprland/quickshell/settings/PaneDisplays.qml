import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// System Settings → Màn hình, theo bố cục macOS Sonoma:
//   ảnh xem trước các màn hình (bấm để chọn) · độ sáng · Độ phân giải dạng ô "Chữ lớn hơn ↔ Nhiều không gian
//   hơn" (thực chất là tỉ lệ Hyprland, ghi kích thước "trông như") · tần số quét · Night Shift.
// Ghi system.conf (monitor.<tên>.mode / .scale); Hyprland áp dụng ngay (hypr/conf/user.lua).
Column {
    id: root
    spacing: 22
    Component.onCompleted: Hyprland.refreshMonitors()
    // sau khi đổi chế độ: đọc lại thông số thật từ Hyprland
    Timer { id: refresh; interval: 600; onTriggered: Hyprland.refreshMonitors() }
    Connections { target: SystemConf; function onValuesChanged() { refresh.restart() } }

    readonly property var monitors: Hyprland.monitors.values
    property int sel: 0
    readonly property var mon: monitors.length > 0 ? monitors[Math.min(sel, monitors.length - 1)] : null
    readonly property var ipc: mon ? (mon.lastIpcObject || {}) : ({})
    readonly property string key: mon ? "monitor." + mon.name : ""
    readonly property bool builtin: mon ? /^(eDP|LVDS|DSI)/.test(mon.name) : false

    // hình nền hiện tại (cho ảnh xem trước)
    property string wallpaper: ""
    FileView {
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/wallpaper.conf"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { const m = text().match(/^\$wallpaper\s*=\s*(.+)$/m); root.wallpaper = m ? m[1].trim() : "" }
    }

    // ── Chế độ (độ phân giải thật @ tần số) ──
    // "2560x1600@165.00Hz" → { value: "2560x1600@165.00", w, h, r }
    readonly property var modes: {
        const seen = {}, out = [];
        for (const m of (ipc.availableModes || [])) {
            const v = m.replace(/Hz$/, "");
            const g = /^(\d+)x(\d+)@([\d.]+)$/.exec(v);
            if (!g || seen[v]) continue;
            seen[v] = true;
            out.push({ value: v, w: +g[1], h: +g[2], r: +g[3] });
        }
        return out.sort((a, b) => b.w * b.h - a.w * a.h || b.r - a.r);
    }
    readonly property int pw: ipc.width || (mon ? mon.width : 0)      // điểm ảnh thật đang dùng
    readonly property int ph: ipc.height || (mon ? mon.height : 0)
    readonly property real rate: ipc.refreshRate || 0
    readonly property var resolutions: {
        const seen = {}, out = [];
        for (const m of modes) { const k = m.w + "x" + m.h; if (!seen[k]) { seen[k] = true; out.push(m) } }
        return out;
    }
    readonly property var rates: modes.filter(m => m.w === pw && m.h === ph)
    readonly property string currentMode: {
        const m = rates.find(x => Math.abs(x.r - rate) < 0.6);
        return m ? m.value : "";
    }
    function setMode(v) { SystemConf.set(key + ".mode", v) }

    // ── "Độ phân giải" kiểu Mac = tỉ lệ: các mức cho ra kích thước logic là số nguyên ──
    readonly property real scaleNow: ipc.scale || (mon ? mon.scale : 1)
    readonly property string scaleSet: SystemConf.get(key + ".scale", "auto")
    readonly property var scales: {
        if (!pw || !ph) return [];
        const cand = [3, 2.5, 2, 1.875, 1.75, 5 / 3, 1.6, 1.5, 4 / 3, 1.25, 1.2, 1];
        let ok = cand.filter(s => {
            const lw = pw / s, lh = ph / s;
            return Math.abs(lw - Math.round(lw)) < 0.01 && Math.abs(lh - Math.round(lh)) < 0.01 && lw >= 1000;
        });
        // bỏ các mức sát nhau (< 6% bề ngang), tối đa 5 ô như macOS
        const out = [];
        for (const s of ok) if (out.length === 0 || (pw / s) / (pw / out[out.length - 1]) > 1.06) out.push(s);
        while (out.length > 5) out.splice(out.length - 2, 1);
        if (!out.some(s => Math.abs(s - scaleNow) < 0.01)) {   // luôn có mức đang dùng
            out.push(scaleNow);
            out.sort((a, b) => b - a);
        }
        return out;
    }
    function pickScale(s) {
        // giữ "auto" khi chọn đúng mức Hyprland tự chọn (để cắm màn hình khác vẫn tự động)
        if (scaleSet === "auto" && Math.abs(s - scaleNow) < 0.01) return;
        SystemConf.set(key + ".scale", String(Math.round(s * 100000) / 100000));
    }

    // ── Ảnh xem trước các màn hình (như macOS) ──
    Item {
        width: parent.width
        height: 168
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 28
            Repeater {
                model: root.monitors
                delegate: Column {
                    id: dv
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.sel
                    readonly property real ratio: modelData.width > 0 ? modelData.height / modelData.width : 0.625
                    spacing: 8
                    Rectangle {   // khung màn hình + hình nền
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 190; height: Math.round(190 * dv.ratio) + 12
                        radius: 10
                        color: "#0b0b0c"
                        border.width: dv.active ? 3 : 1
                        border.color: dv.active ? Theme.accent : Theme.fg(0.2)
                        Image {
                            anchors.fill: parent; anchors.margins: 6
                            source: root.wallpaper ? "file://" + root.wallpaper : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(380, 240)
                            asynchronous: true
                            Rectangle { width: parent.width; height: 5; color: Qt.rgba(0, 0, 0, 0.45) }   // thanh menu
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sel = dv.index }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        textFormat: Text.PlainText
                        text: /^(eDP|LVDS|DSI)/.test(dv.modelData.name) ? Tr.t("Built-in Display", "Màn hình tích hợp")
                              : (((dv.modelData.lastIpcObject || {}).model || "") || dv.modelData.name)
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: dv.active ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }

    SGroup {
        visible: root.mon !== null
        footer: root.pw + " × " + root.ph + (root.rate ? " · " + Math.round(root.rate) + " Hz" : "")
                + " · " + Tr.t("looks like ", "trông như ") + Math.round(root.pw / root.scaleNow) + " × " + Math.round(root.ph / root.scaleNow)
                + ((root.ipc.make || root.ipc.model) ? " · " + ((root.ipc.make || "") + " " + (root.ipc.model || "")).trim() : "")
        SRow {
            visible: root.builtin && SysInfo.brightness >= 0
            title: Tr.t("Brightness", "Độ sáng")
            SSlider {
                implicitWidth: 300
                minIcon: 0xF00DE; maxIcon: 0xF00E0
                value: SysInfo.brightness / 100
                onMoved: v => SysInfo.setBrightness(Math.round(v * 100))
            }
        }
        // Độ phân giải: ô "Chữ lớn hơn" … "Nhiều không gian hơn"
        Item {
            width: parent.width
            height: 158
            Rectangle { visible: parent.y > 0; x: 12; width: parent.width - 24; height: 1; color: Theme.fg(0.07) }
            Text {
                x: 12; y: 12
                textFormat: Text.PlainText
                text: Tr.t("Resolution", "Độ phân giải")
                color: Theme.text; font.family: Theme.font; font.pixelSize: 13
            }
            Row {
                id: tiles
                anchors.horizontalCenter: parent.horizontalCenter
                y: 40
                spacing: 14
                Repeater {
                    model: root.scales
                    delegate: Column {
                        id: tile
                        required property real modelData
                        required property int index
                        readonly property bool on: Math.abs(modelData - root.scaleNow) < 0.01
                        readonly property int lw: Math.round(root.pw / modelData)
                        readonly property int lh: Math.round(root.ph / modelData)
                        spacing: 5
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 92; height: 62; radius: 8
                            color: tMa.containsMouse && !tile.on ? Theme.fg(0.10) : Theme.fg(0.06)
                            border.width: tile.on ? 2 : 1
                            border.color: tile.on ? Theme.accent : Theme.fg(0.12)
                            // màn hình thu nhỏ: chữ "Aa" nhỏ dần khi nhiều không gian hơn
                            Rectangle {
                                anchors.centerIn: parent
                                width: 64; height: 40; radius: 3
                                color: Theme.dark ? "#3a3a3c" : "#d8d8dc"
                                clip: true
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: "Aa"
                                    color: Theme.text
                                    font.family: Theme.font
                                    font.pixelSize: Math.max(7, Math.round(13 * tile.modelData / Math.max(...root.scales) + 4))
                                }
                            }
                            MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pickScale(tile.modelData) }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.PlainText
                            text: tile.lw + " × " + tile.lh
                            color: tile.on ? Theme.text : Theme.textDim
                            font.family: Theme.font; font.pixelSize: 11; font.weight: tile.on ? Font.DemiBold : Font.Normal
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.PlainText
                            text: tile.index === 0 ? Tr.t("Larger Text", "Chữ lớn hơn")
                                  : tile.index === root.scales.length - 1 ? Tr.t("More Space", "Nhiều chỗ hơn")
                                  : tile.on && root.scaleSet === "auto" ? Tr.t("Default", "Mặc định") : " "
                            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 10
                        }
                    }
                }
            }
        }
        SRow {
            visible: root.rates.length > 1
            title: Tr.t("Refresh rate", "Tần số quét")
            subtitle: root.rates.length > 0 && root.currentMode === root.rates[0].value ? Tr.t("Smoothest motion", "Chuyển động mượt nhất")
                                                                                         : Tr.t("Lower rates save battery", "Tần số thấp hơn đỡ tốn pin")
            SSelect {
                implicitWidth: 160
                options: root.rates.map(m => ({ value: m.value, label: (Math.round(m.r * 100) / 100) + " Hz" }))
                value: root.currentMode
                onPicked: v => root.setMode(v)
            }
        }
        SRow {   // màn hình rời thường có nhiều độ phân giải thật
            visible: root.resolutions.length > 1
            title: Tr.t("Display mode", "Chế độ màn hình")
            subtitle: Tr.t("Native resolution gives the sharpest picture", "Độ phân giải gốc cho hình nét nhất")
            SSelect {
                implicitWidth: 200
                options: root.resolutions.map((m, i) => ({ value: m.w + "x" + m.h, label: m.w + " × " + m.h + (i === 0 ? Tr.t(" (native)", " (gốc)") : "") }))
                value: root.pw + "x" + root.ph
                onPicked: v => { const m = root.modes.find(x => x.w + "x" + x.h === v); if (m) root.setMode(m.value) }
            }
        }
        SRow {
            visible: SystemConf.get(root.key + ".mode", "") !== "" || root.scaleSet !== "auto"
            title: Tr.t("Custom settings", "Đang dùng tuỳ chỉnh")
            subtitle: Tr.t("Return to what this display recommends", "Trả về thiết lập khuyên dùng của màn hình")
            SButton {
                text: Tr.t("Restore Defaults", "Khôi phục mặc định")
                onClicked: { SystemConf.unset(root.key + ".mode"); SystemConf.unset(root.key + ".scale") }
            }
        }
    }

    // ── Night Shift ──
    property bool hasSunset: false
    Process {
        id: sunsetCheck
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.hasSunset = code === 0
    }
    Process {
        id: sunsetInstall
        command: ["pkexec", "dnf", "install", "-y", "hyprsunset"]
        onExited: sunsetCheck.running = true
    }
    SGroup {
        title: "Night Shift"
        footer: root.hasSunset ? Tr.t("Warmer colours are easier on the eyes at night.", "Màu ấm hơn dễ chịu cho mắt vào ban đêm.")
                               : Tr.t("Night Shift uses hyprsunset (package from Fedora).", "Night Shift dùng hyprsunset (gói của Fedora).")
        SRow {
            visible: !root.hasSunset
            iconCode: 0xF0594; iconTint: "#ff9f0a"
            title: Tr.t("Night Shift is not installed", "Chưa cài Night Shift")
            subtitle: sunsetInstall.running ? Tr.t("Installing…", "Đang cài…") : Tr.t("Needs your password", "Cần mật khẩu của bạn")
            SButton {
                enabled: !sunsetInstall.running
                primary: true
                text: Tr.t("Install", "Cài đặt")
                onClicked: sunsetInstall.running = true
            }
        }
        SRow {
            visible: root.hasSunset
            title: Tr.t("Turn on Night Shift", "Bật Night Shift")
            MacSwitch {
                checked: SystemConf.getBool("night.enabled", false)
                onToggled: v => SystemConf.set("night.enabled", v ? 1 : 0)
            }
        }
        SRow {
            visible: root.hasSunset
            title: Tr.t("Colour temperature", "Nhiệt độ màu")
            subtitle: Math.round(SystemConf.getNum("night.temperature", 4500)) + " K"
            SSlider {
                implicitWidth: 260
                // như macOS: trái = ít ấm (6500 K), phải = ấm hơn (2500 K)
                minLabel: Tr.t("Less Warm", "Ít ấm"); maxLabel: Tr.t("More Warm", "Ấm hơn")
                value: 1 - (SystemConf.getNum("night.temperature", 4500) - 2500) / 4000
                onMoved: v => {
                    SystemConf.setSoon("night.temperature", Math.round((2500 + (1 - v) * 4000) / 100) * 100);
                    if (!SystemConf.getBool("night.enabled", false)) SystemConf.setSoon("night.enabled", 1);
                }
            }
        }
    }
}
