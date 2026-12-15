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
    readonly property var resolutionOptions: {
        const out = resolutions.map((m, i) => ({ value: m.w + "x" + m.h, label: m.w + " × " + m.h + (i === 0 ? Tr.t("  (native)", "  (gốc)") : "") }));
        const top = resolutions[0];
        if (!top) return out;
        const ar = top.w / top.h;
        const common = [[3840, 2400], [3840, 2160], [2880, 1800], [2560, 1600], [2560, 1440], [2560, 1080], [1920, 1200], [1920, 1080],
                        [1680, 1050], [1600, 900], [1440, 900], [1366, 768], [1280, 800], [1280, 720]];
        for (const [w, h] of common) {
            if (w >= top.w || Math.abs(w / h - ar) > 0.02 || out.some(o => o.value === w + "x" + h)) continue;
            out.push({ value: w + "x" + h, label: w + " × " + h });
        }
        if (!out.some(o => o.value === pw + "x" + ph)) out.push({ value: pw + "x" + ph, label: pw + " × " + ph });
        return out;
    }
    readonly property var rates: modes.filter(m => m.w === pw && m.h === ph)
    // chạy pin: màn hình tích hợp tạm ~60 Hz (hypr/conf/power.lua) — ô chọn vẫn hiện tần số NGƯỜI DÙNG đã chọn
    readonly property bool batteryLimited: mon ? DisplayChange.batteryLimited(mon.name) && rates.length > 1 : false
    readonly property string currentMode: {
        if (batteryLimited) {
            const saved = SystemConf.get(key + ".mode", "");
            if (rates.some(x => x.value === saved)) return saved;
            if (saved === "" || saved === "preferred" || saved === "highrr") return rates[0].value;
        }
        const m = rates.find(x => Math.abs(x.r - rate) < 0.6);
        return m ? m.value : "";
    }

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

    // ── Ảnh xem trước các màn hình (như macOS): laptop có thân máy, màn hình rời có chân đế ──
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 36
        topPadding: 6
        Repeater {
            model: root.monitors
            delegate: Column {
                id: dv
                required property var modelData
                required property int index
                readonly property bool active: index === root.sel
                readonly property bool laptop: /^(eDP|LVDS|DSI)/.test(modelData.name)
                readonly property real ratio: modelData.width > 0 ? modelData.height / modelData.width : 0.625
                readonly property int sw: root.monitors.length > 1 ? 170 : 210        // bề ngang màn hình
                spacing: 0
                // Màn hình: viền đen bo góc, hình nền, thanh menu và Dock thu nhỏ
                Rectangle {
                    id: bezel
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: dv.sw; height: Math.round(dv.sw * dv.ratio) + 10
                    radius: 11
                    color: "#111113"
                    border.width: dv.active && root.monitors.length > 1 ? 2 : 1
                    border.color: dv.active && root.monitors.length > 1 ? Theme.accent : Qt.rgba(0, 0, 0, 0.5)
                    Item {
                        id: scr
                        anchors.fill: parent; anchors.margins: 5
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: root.wallpaper ? "file://" + root.wallpaper : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(420, 280)
                            asynchronous: true
                        }
                        Rectangle { width: parent.width; height: 5; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.18 : 0.45) }   // thanh menu
                        Rectangle {   // Dock
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom; anchors.bottomMargin: 3
                            width: parent.width * 0.42; height: 8; radius: 3
                            color: Qt.rgba(1, 1, 1, 0.35)
                            border.width: 0.5; border.color: Qt.rgba(1, 1, 1, 0.5)
                        }
                    }
                    Rectangle {   // tai thỏ / camera
                        visible: dv.laptop
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 1; width: 3; height: 3; radius: 1.5; color: "#3a3a3c"
                    }
                    MouseArea { anchors.fill: parent; cursorShape: root.monitors.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: root.sel = dv.index }
                }
                // Laptop: thân máy dẹt có khe mở nắp
                Item {
                    visible: dv.laptop
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: dv.sw + 34; height: 9
                    Rectangle {
                        anchors.fill: parent
                        radius: 4
                        gradient: Gradient {
                            GradientStop { position: 0; color: Theme.dark ? "#8e8e93" : "#d1d1d6" }
                            GradientStop { position: 1; color: Theme.dark ? "#48484a" : "#9a9aa0" }
                        }
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 34; height: 3; radius: 1.5
                        color: Theme.dark ? "#3a3a3c" : "#8e8e93"
                    }
                }
                // Màn hình rời: cổ và chân đế
                Rectangle {
                    visible: !dv.laptop
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 26; height: 16
                    color: Theme.dark ? "#636366" : "#b8b8bd"
                }
                Rectangle {
                    visible: !dv.laptop
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 76; height: 5; radius: 2.5
                    color: Theme.dark ? "#8e8e93" : "#a1a1a6"
                }
                Item { width: 1; height: 10 }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    text: dv.laptop ? Tr.t("Built-in Display", "Màn hình tích hợp")
                          : (((dv.modelData.lastIpcObject || {}).model || "") || dv.modelData.name)
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    readonly property var o: dv.modelData.lastIpcObject || ({})
                    text: Math.round((o.width || dv.modelData.width) / (o.scale || 1)) + " × " + Math.round((o.height || dv.modelData.height) / (o.scale || 1))
                          + (o.refreshRate ? " · " + Math.round(o.refreshRate) + " Hz" : "")
                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
    }

    SGroup {
        visible: root.mon !== null
        footer: Tr.t("Native resolution ", "Độ phân giải gốc ") + root.pw + " × " + root.ph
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
            height: 186
            Rectangle { visible: parent.y > 0; x: 12; width: parent.width - 24; height: 1; color: Theme.fg(0.07) }
            Text {
                x: 12; y: 12
                textFormat: Text.PlainText
                text: Tr.t("Scaling", "Thu phóng")
                color: Theme.text; font.family: Theme.font; font.pixelSize: 13
            }
            Text {
                x: 12; y: 30
                textFormat: Text.PlainText
                text: Tr.t("Makes text and windows bigger or smaller. The screen keeps its full sharpness.",
                           "Làm chữ và cửa sổ to hay nhỏ hơn. Màn hình vẫn giữ nguyên độ nét.")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
            }
            Row {
                id: tiles
                anchors.horizontalCenter: parent.horizontalCenter
                y: 56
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
                        // Ô: hình nền + cửa sổ thu nhỏ; càng "nhiều chỗ" cửa sổ càng nhỏ
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 100; height: 66; radius: 9
                            color: "transparent"
                            border.width: tile.on ? 2.5 : 0
                            border.color: Theme.accent
                            Rectangle {
                                id: mini
                                anchors.fill: parent; anchors.margins: tile.on ? 4 : 0
                                radius: tile.on ? 6 : 9
                                color: "#111113"
                                border.width: 1; border.color: Theme.fg(0.15)
                                Item {
                                    anchors.fill: parent; anchors.margins: 2
                                    clip: true
                                    Image {
                                        anchors.fill: parent
                                        source: root.wallpaper ? "file://" + root.wallpaper : ""
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize: Qt.size(200, 130)
                                        asynchronous: true
                                    }
                                    // cửa sổ: tỉ lệ nghịch với kích thước logic
                                    Rectangle {
                                        readonly property real k: root.scales.length > 0 ? (root.pw / Math.max(...root.scales)) / tile.lw : 1
                                        anchors.centerIn: parent
                                        width: parent.width * (0.35 + 0.5 * k); height: parent.height * (0.32 + 0.5 * k)
                                        radius: 3
                                        color: Theme.dark ? "#2c2c2e" : "#ffffff"
                                        Row {
                                            x: 3; y: 3; spacing: 2
                                            Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]; Rectangle { required property string modelData; width: 3; height: 3; radius: 1.5; color: modelData } }
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            anchors.verticalCenterOffset: 2
                                            textFormat: Text.PlainText
                                            text: "Aa"
                                            color: Theme.text
                                            font.family: Theme.font
                                            font.pixelSize: Math.max(6, Math.round(15 * parent.k))
                                        }
                                    }
                                }
                            }
                            MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pickScale(tile.modelData) }
                            Rectangle { anchors.fill: parent; radius: 9; color: Theme.fg(0.06); visible: tMa.containsMouse && !tile.on }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.PlainText
                            text: Math.round(tile.modelData * 100) + "%"
                            color: tile.on ? Theme.text : Theme.textDim
                            font.family: Theme.font; font.pixelSize: 12; font.weight: tile.on ? Font.DemiBold : Font.Normal
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.PlainText
                            text: Tr.t("looks like ", "trông như ") + tile.lw + "×" + tile.lh
                            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 10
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
        SRow {   // độ phân giải thật (chế độ màn hình), khác với thu phóng ở trên
            title: Tr.t("Resolution", "Độ phân giải")
            subtitle: root.pw === (root.resolutions[0] || {}).w && root.ph === (root.resolutions[0] || {}).h
                      ? Tr.t("Real pixels sent to the screen. Native is the sharpest", "Số điểm ảnh thật của màn hình. Gốc là nét nhất")
                      : Tr.t("Lower than native: the picture is stretched", "Thấp hơn gốc: hình được kéo giãn, kém nét hơn")
            SSelect {
                implicitWidth: 230
                options: root.resolutionOptions
                value: root.pw + "x" + root.ph
                onPicked: v => {
                    const m = root.modes.find(x => x.w + "x" + x.h === v);
                    // độ phân giải mới: để Hyprland tự chọn thu phóng; hỏi giữ / hoàn tác
                    DisplayChange.apply(root.mon.name, { mode: m ? m.value : v + "@60", scale: null });
                }
            }
        }
        SRow {
            visible: root.rates.length > 1
            title: Tr.t("Refresh rate", "Tần số quét")
            subtitle: root.batteryLimited && root.rate > 0 && root.rate < (root.rates.find(x => x.value === root.currentMode) || { r: 0 }).r - 1
                      ? Tr.t("On battery: ", "Đang dùng pin: ") + Math.round(root.rate) + Tr.t(" Hz to save power", " Hz để tiết kiệm điện")
                      : root.rates.length > 0 && root.currentMode === root.rates[0].value ? Tr.t("Smoothest motion", "Chuyển động mượt nhất")
                                                                                         : Tr.t("Lower rates save battery", "Tần số thấp hơn đỡ tốn pin")
            SSelect {
                implicitWidth: 160
                options: root.rates.map(m => ({ value: m.value, label: (Math.round(m.r * 100) / 100) + " Hz" }))
                value: root.currentMode
                onPicked: v => DisplayChange.apply(root.mon.name, { mode: v })
            }
        }
        SRow {
            visible: SystemConf.get(root.key + ".mode", "") !== "" || root.scaleSet !== "auto"
            title: Tr.t("Custom settings", "Đang dùng tuỳ chỉnh")
            subtitle: Tr.t("Return to what this display recommends", "Trả về thiết lập khuyên dùng của màn hình")
            SButton {
                text: Tr.t("Restore Defaults", "Khôi phục mặc định")
                onClicked: SystemConf.get(root.key + ".mode", "") !== ""
                           ? DisplayChange.apply(root.mon.name, { mode: null, scale: null })
                           : SystemConf.unset(root.key + ".scale")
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
