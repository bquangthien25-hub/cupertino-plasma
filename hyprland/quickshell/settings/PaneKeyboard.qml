import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Bàn phím: lặp phím, nguồn nhập, phím bổ trợ, phím tắt (đổi được — ghi
// system.conf, Hyprland gắn lại ngay qua hypr/conf/user.lua).
Column {
    id: root
    spacing: 22

    readonly property real rate: SystemConf.getNum("input.repeat_rate", 35)      // 10..80 lần/giây
    readonly property real delay: SystemConf.getNum("input.repeat_delay", 300)   // 150..1000 ms

    // Phím tắt đổi được — khớp danh sách trong scripts/system-settings.sh và hypr/conf/user.lua
    readonly property var shortcuts: [
        { id: "spotlight", name: "Spotlight", def: "SUPER + space" },
        { id: "launchpad", name: "Launchpad", def: "SUPER + A" },
        { id: "mission_control", name: "Mission Control", def: "SUPER + Tab" },
        { id: "terminal", name: "Terminal", def: "CTRL + ALT + T" },
        { id: "clipboard", name: Tr.t("Clipboard history", "Lịch sử clipboard"), def: "SUPER + V" },
        { id: "emoji", name: Tr.t("Emoji & Symbols", "Emoji & ký hiệu"), def: "SUPER + period" },
        { id: "screenshot_full", name: Tr.t("Screenshot: whole screen", "Chụp toàn màn hình"), def: "Print" },
        { id: "screenshot_region", name: Tr.t("Screenshot: selected area", "Chụp vùng đã chọn"), def: "SHIFT + Print" },
        { id: "screenshot_annotate", name: Tr.t("Screenshot & markup", "Chụp và chú thích"), def: "CTRL + SHIFT + Print" },
        { id: "screen_record", name: Tr.t("Record screen (start / stop)", "Quay màn hình (bắt đầu / dừng)"), def: "SUPER + ALT + R" },
        { id: "lock", name: Tr.t("Lock Screen", "Khoá màn hình"), def: "SUPER + L" },
        { id: "force_quit", name: Tr.t("Force Quit", "Buộc thoát"), def: "CTRL + ALT + Escape" }
    ]
    // ── Bộ gõ tiếng Việt (fcitx5) — đọc/ghi qua D-Bus bằng scripts/ime-settings.py, không cần fcitx5-configtool ──
    property var ime: ({ running: false, unikey: {} })
    property bool imeLoaded: false
    function imeSet(args) {
        // cập nhật giao diện ngay, rồi lấy lại trạng thái thật từ fcitx5
        imeProc.command = [SysInfo.scripts + "/ime-settings.py"].concat(args);
        imeProc.running = true;
    }
    function uk(key) { return (ime.unikey || {})[key] }
    function ukSet(key, val) {
        const c = Object.assign({}, ime); c.unikey = Object.assign({}, ime.unikey); c.unikey[key] = val; ime = c;
        imeSet(["unikey", key, val]);
    }
    Process {
        id: imeProc
        command: [SysInfo.scripts + "/ime-settings.py", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: { try { root.ime = JSON.parse(text) } catch (e) {} root.imeLoaded = true }
        }
    }
    readonly property var triggerOpts: [
        { value: "Control+space", label: "Ctrl + Space" }, { value: "Control+Shift_L", label: "Ctrl + Shift" },
        { value: "Alt+Shift_L", label: "Alt + Shift" }, { value: "Super+space", label: "Super + Space" },
        { value: "Shift+space", label: "Shift + Space" }
    ]

    function comboOf(s) { return SystemConf.get("shortcut." + s.id, s.def) }

    // "SUPER + SHIFT + S" → "Super + Shift + S"
    readonly property var glyphs: ({ SUPER: "Super", CTRL: "Ctrl", SHIFT: "Shift", ALT: "Alt", space: "Space", Return: "Enter", Escape: "Esc",
                                     up: "↑", down: "↓", left: "←", right: "→", Tab: "Tab", BackSpace: "Backspace", Delete: "Delete",
                                     grave: "`", minus: "-", equal: "=", comma: ",", period: ".", slash: "/" })
    function pretty(combo) {
        if (!combo || combo === "none") return Tr.t("None", "Không có");
        return combo.split(" + ").map(t => glyphs[t] || t).join(" + ");
    }

    // ── Ghi phím tắt ──
    property string recording: ""      // id hành động đang ghi
    function startRecording(id) {
        recording = id;
        SystemConf.record(true);       // nhường mọi phím tắt Hyprland cho cửa sổ này
        recTimeout.restart();
        catcher.forceActiveFocus();
    }
    function stopRecording() {
        if (recording === "") return;
        recording = "";
        recTimeout.stop();
        SystemConf.record(false);
    }
    Component.onDestruction: stopRecording()
    Timer { id: recTimeout; interval: 10000; onTriggered: root.stopRecording() }

    // Qt key → tên phím xkb mà Hyprland hiểu (bàn phím US: Shift+số cho ra ký hiệu → đổi về số)
    readonly property var shifted: ({ "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0",
                                      "~": "grave", "_": "minus", "+": "equal", "<": "comma", ">": "period", "?": "slash" })
    function keyName(e) {
        const k = e.key;
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k);
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k);
        if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1);
        const named = {};
        named[Qt.Key_Space] = "space"; named[Qt.Key_Return] = "Return"; named[Qt.Key_Enter] = "Return";
        named[Qt.Key_Tab] = "Tab"; named[Qt.Key_Backtab] = "Tab"; named[Qt.Key_Escape] = "Escape";
        named[Qt.Key_Backspace] = "BackSpace"; named[Qt.Key_Delete] = "Delete";
        named[Qt.Key_Up] = "up"; named[Qt.Key_Down] = "down"; named[Qt.Key_Left] = "left"; named[Qt.Key_Right] = "right";
        named[Qt.Key_Home] = "Home"; named[Qt.Key_End] = "End"; named[Qt.Key_PageUp] = "Prior"; named[Qt.Key_PageDown] = "Next";
        named[Qt.Key_QuoteLeft] = "grave"; named[Qt.Key_Minus] = "minus"; named[Qt.Key_Equal] = "equal";
        named[Qt.Key_Comma] = "comma"; named[Qt.Key_Period] = "period"; named[Qt.Key_Slash] = "slash";
        if (named[k]) return named[k];
        if (e.text && shifted[e.text]) return shifted[e.text];
        return "";
    }
    Item {
        id: catcher
        width: 0; height: 0
        Keys.onPressed: e => {
            if (root.recording === "") return;
            e.accepted = true;
            const mods = [];
            if (e.modifiers & Qt.MetaModifier) mods.push("SUPER");
            if (e.modifiers & Qt.ControlModifier) mods.push("CTRL");
            if (e.modifiers & Qt.AltModifier) mods.push("ALT");
            if (e.modifiers & Qt.ShiftModifier) mods.push("SHIFT");
            const key = root.keyName(e);
            if (key === "") return;                                   // mới chỉ bấm phím bổ trợ
            if (key === "Escape" && mods.length === 0) { root.stopRecording(); return; }
            if (mods.length === 0 || mods.length > 3) return;         // phím tắt cần Super / Ctrl / Alt / Shift
            SystemConf.set("shortcut." + root.recording, mods.concat([key]).join(" + "));
            root.stopRecording();
        }
    }

    SGroup {
        title: Tr.t("Key Repeat", "Lặp phím")
        SRow {
            title: Tr.t("Key repeat rate", "Tốc độ lặp phím")
            subtitle: Math.round(root.rate) + Tr.t(" per second", " lần/giây")
            SSlider {
                implicitWidth: 260
                ticks: 8
                minLabel: Tr.t("Slow", "Chậm"); maxLabel: Tr.t("Fast", "Nhanh")
                value: (root.rate - 10) / 70
                onMoved: v => SystemConf.setSoon("input.repeat_rate", Math.round(10 + v * 70))
            }
        }
        SRow {
            title: Tr.t("Delay until repeat", "Thời gian chờ lặp")
            subtitle: Math.round(root.delay) + " ms"
            SSlider {
                implicitWidth: 260
                ticks: 6
                // như macOS: trái = chờ lâu, phải = ngắn
                minLabel: Tr.t("Long", "Lâu"); maxLabel: Tr.t("Short", "Ngắn")
                value: 1 - (root.delay - 150) / 850
                onMoved: v => SystemConf.setSoon("input.repeat_delay", Math.round((150 + (1 - v) * 850) / 10) * 10)
            }
        }
    }
    SGroup {
        title: Tr.t("Vietnamese Input", "Gõ tiếng Việt")
        footer: !root.imeLoaded ? "" : !root.ime.running
              ? Tr.t("The input method (fcitx5) isn't running.", "Bộ gõ (fcitx5) chưa chạy.")
              : Tr.t("Click E/V in the menu bar or press the shortcut to switch between English and Vietnamese.",
                     "Bấm E/V trên Menu Bar hoặc phím tắt để chuyển giữa tiếng Anh và tiếng Việt.")
        SRow {
            title: Tr.t("Input engine", "Bộ gõ")
            visible: root.ime.running && (root.ime.engines || []).length > 1
            SSelect { value: root.ime.engine
                      options: (root.ime.engines || []).map(e => ({ value: e, label: e.charAt(0).toUpperCase() + e.slice(1) }))
                      onPicked: v => root.imeSet(["engine", v]) }
        }
        SRow {
            title: Tr.t("Typing method", "Kiểu gõ")
            subtitle: root.uk("InputMethod") === "Telex" ? "aa → â, w → ư, s → sắc…" : root.uk("InputMethod") === "VNI" ? "a6 → â, u7 → ư, 1 → sắc…" : ""
            enabled: root.ime.running
            SSelect { value: root.uk("InputMethod")
                      options: ["Telex", "VNI", "VIQR", "Simple Telex", "Simple Telex2", "Microsoft Vietnamese"].map(m => ({ value: m, label: m }))
                      onPicked: v => root.ukSet("InputMethod", v) }
        }
        SRow {
            title: Tr.t("Switch E/V", "Chuyển E/V")
            enabled: root.ime.running
            SSelect { value: root.ime.trigger; options: root.triggerOpts; placeholder: root.ime.trigger || "—"
                      onPicked: v => root.imeSet(["trigger", v]) }
        }
        SRow {
            title: Tr.t("Remember E/V", "Ghi nhớ E/V")
            enabled: root.ime.running
            SSegmented {
                value: root.ime.share || "All"
                options: [ { value: "All", label: Tr.t("Everywhere", "Chung") },
                           { value: "Program", label: Tr.t("Per app", "Từng app") },
                           { value: "No", label: Tr.t("Per window", "Từng cửa sổ") } ]
                onPicked: v => { const c = Object.assign({}, root.ime); c.share = v; root.ime = c; root.imeSet(["share", v]) }
            }
        }
    }
    SGroup {
        visible: root.ime.running
        title: Tr.t("Unikey Options", "Tuỳ chọn Unikey")
        Repeater {
            model: [
                { key: "SpellCheck", en: "Check spelling", vi: "Kiểm tra chính tả", sub: Tr.t("Only add marks to valid Vietnamese words", "Chỉ bỏ dấu cho từ tiếng Việt hợp lệ") },
                { key: "AutoNonVnRestore", en: "Restore keys for non-Vietnamese words", vi: "Tự khôi phục từ không phải tiếng Việt", sub: Tr.t("e.g. typing “class” stays “class”", "vd. gõ “class” vẫn ra “class”") },
                { key: "ModernStyle", en: "Modern tone placement (oà, uý)", vi: "Bỏ dấu kiểu mới (oà, uý)", sub: Tr.t("Off: òa, úy", "Tắt: òa, úy") },
                { key: "FreeMarking", en: "Type marks anywhere", vi: "Bỏ dấu tự do", sub: Tr.t("Add tone marks after finishing the word", "Gõ dấu sau khi gõ xong từ") },
                { key: "ProcessWAtBegin", en: "W at word start → Ư", vi: "Gõ W đầu từ thành Ư", sub: "" },
                { key: "Macro", en: "Text shortcuts (macro)", vi: "Gõ tắt (macro)", sub: "" }
            ]
            SRow {
                required property var modelData
                title: Tr.t(modelData.en, modelData.vi)
                subtitle: modelData.sub
                MacSwitch { checked: root.uk(modelData.key) === "True"; onToggled: v => root.ukSet(modelData.key, v ? "True" : "False") }
            }
        }
        SRow {
            title: Tr.t("Output charset", "Bảng mã")
            subtitle: root.uk("OutputCharset") !== "Unicode" ? Tr.t("Most apps expect Unicode", "Đa số app cần Unicode") : ""
            SSelect { value: root.uk("OutputCharset")
                      options: ["Unicode", "TCVN3", "VNI Win", "VIQR", "BK HCM 2", "CString", "NCR Decimal", "NCR Hex"].map(m => ({ value: m, label: m }))
                      onPicked: v => root.ukSet("OutputCharset", v) }
        }
    }
    SGroup {
        title: Tr.t("Other Shortcuts", "Phím tắt khác")
        footer: Tr.t("Copy, paste, undo… stay as usual: Ctrl+C, Ctrl+V, Ctrl+Z. Super is the Windows key.",
                     "Sao chép, dán, hoàn tác… giữ như thường: Ctrl+C, Ctrl+V, Ctrl+Z. Super là phím Windows.")
        SRow { title: Tr.t("Switch apps", "Chuyển ứng dụng"); Text { textFormat: Text.PlainText; text: "Alt + Tab"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Close window", "Đóng cửa sổ"); Text { textFormat: Text.PlainText; text: "Alt + F4"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Maximize / restore", "Phóng to / trả cỡ cũ"); Text { textFormat: Text.PlainText; text: "Super + ↑"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Minimize to Dock", "Thu nhỏ xuống Dock"); Text { textFormat: Text.PlainText; text: "Super + ↓"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Full screen", "Toàn màn hình"); Text { textFormat: Text.PlainText; text: "Super + F"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Files", "Trình quản lý tệp"); Text { textFormat: Text.PlainText; text: "Super + E"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Switch Space", "Chuyển màn hình ảo"); Text { textFormat: Text.PlainText; text: "Ctrl + Alt + ← / →  ·  Super + 1…9"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Move window to Space", "Chuyển cửa sổ sang màn hình ảo"); Text { textFormat: Text.PlainText; text: "Super + Shift + 1…9"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("System Settings", "Cài đặt hệ thống"); Text { textFormat: Text.PlainText; text: "Super + I"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Log out", "Đăng xuất"); Text { textFormat: Text.PlainText; text: "Ctrl + Alt + Delete"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
    }
    SGroup {
        title: Tr.t("Keyboard Shortcuts", "Phím tắt")
        footer: Tr.t("Click a shortcut, then press the new key combination (with Super, Ctrl, Alt or Shift). Esc cancels.",
                     "Bấm vào một phím tắt rồi nhấn tổ hợp phím mới (có Super, Ctrl, Alt hoặc Shift). Esc để huỷ.")
        Repeater {
            model: root.shortcuts
            SRow {
                id: sr
                required property var modelData
                readonly property string combo: root.comboOf(modelData)
                readonly property var clash: combo === "none" ? null
                    : root.shortcuts.find(o => o.id !== modelData.id && root.comboOf(o) === combo)
                title: modelData.name
                subtitle: clash ? Tr.t("Also used by ", "Trùng với ") + clash.name : ""
                Rectangle {
                    readonly property bool rec: root.recording === sr.modelData.id
                    implicitWidth: Math.max(90, keyText.implicitWidth + 20)
                    implicitHeight: 24
                    radius: 6
                    color: rec ? Theme.accent : keyMa.containsMouse ? Theme.fg(0.17) : Theme.fg(0.12)
                    border.width: sr.clash ? 1 : 0
                    border.color: "#ff9f0a"
                    Text {
                        id: keyText
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: parent.rec ? Tr.t("Type shortcut…", "Nhấn phím tắt…") : root.pretty(sr.combo)
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    MouseArea {
                        id: keyMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.rec ? root.stopRecording() : root.startRecording(sr.modelData.id)
                    }
                }
                SButton {
                    visible: SystemConf.values["shortcut." + sr.modelData.id] !== undefined
                    text: "↺"
                    onClicked: SystemConf.unset("shortcut." + sr.modelData.id)
                }
            }
        }
    }
}
