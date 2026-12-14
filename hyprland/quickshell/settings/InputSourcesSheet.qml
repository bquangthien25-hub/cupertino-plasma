import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// Cài đặt → Bàn phím → Nguồn nhập…: gõ tiếng Việt (fcitx5 + Unikey), đọc/ghi qua scripts/ime-settings.py.
SSheet {
    id: root
    title: Tr.t("Input Sources", "Nguồn nhập")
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
}
