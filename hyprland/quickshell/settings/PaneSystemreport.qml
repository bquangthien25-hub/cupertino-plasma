import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Giới thiệu → Báo cáo hệ thống (tự làm, thay kitty + fastfetch).
// Dữ liệu: scripts/system-report.py (JSON theo nhóm, khoá ổn định → dịch ở đây).
Column {
    id: root
    spacing: 22

    property var sections: []
    property bool copied: false
    Component.onCompleted: proc.running = true

    readonly property var titles: ({
        hardware: ["Hardware", "Phần cứng"], displays: ["Displays", "Màn hình"], storage: ["Storage", "Lưu trữ"],
        power: ["Power", "Nguồn điện"], network: ["Network", "Mạng"], software: ["Software", "Phần mềm"]
    })
    readonly property var labels: ({
        model: ["Model", "Máy"], model_id: ["Model Name", "Tên dòng máy"], board: ["Board", "Bo mạch"],
        firmware: ["Firmware", "Firmware (BIOS)"], cpu: ["Processor", "Bộ xử lý"], cores: ["Cores / Threads", "Nhân / Luồng"],
        max_freq: ["Max Speed", "Xung tối đa"], memory: ["Memory", "Bộ nhớ"], memory_used: ["Memory Used", "Đang dùng"],
        swap: ["Swap", "Swap"], gpu: ["Graphics", "Đồ hoạ"], display: ["Display", "Màn hình"], disk: ["Disk", "Ổ đĩa"],
        root_fs: ["System Volume", "Phân vùng hệ thống"], battery: ["Battery", "Pin"], battery_health: ["Maximum Capacity", "Dung lượng tối đa"],
        battery_cycles: ["Cycle Count", "Số lần sạc"], battery_model: ["Battery Model", "Mẫu pin"], netdev: ["Interface", "Giao diện mạng"],
        os: ["Operating System", "Hệ điều hành"], kernel: ["Kernel", "Kernel"], desktop: ["Desktop", "Môi trường"],
        shell_ui: ["Shell", "Giao diện"], host: ["Computer Name", "Tên máy"], user: ["User", "Người dùng"],
        uptime: ["Time Since Boot", "Thời gian chạy"], packages: ["Packages", "Gói phần mềm"], shell: ["Terminal Shell", "Shell dòng lệnh"],
        locale: ["Locale", "Ngôn ngữ hệ thống"], secure_boot: ["Secure Boot", "Secure Boot"]
    })
    function label(k) { const l = labels[k]; return l ? Tr.t(l[0], l[1]) : k }
    function value(k, v) { return k === "secure_boot" ? (v === "on" ? Tr.t("On", "Bật") : Tr.t("Off", "Tắt")) : v }

    Process {
        id: proc
        command: [SysInfo.scripts + "/system-report.py"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.sections = JSON.parse(text) } catch (e) { console.warn("system-report:", e) } }
        }
    }

    // Báo cáo dạng chữ để dán vào issue / gửi hỗ trợ
    function asText() {
        let out = "";
        for (const s of sections) {
            if (!s.rows.length) continue;
            out += "== " + Tr.t(titles[s.id][0], titles[s.id][1]) + " ==\n";
            for (const r of s.rows) out += label(r[0]) + ": " + value(r[0], r[1]) + "\n";
            out += "\n";
        }
        return out.trim() + "\n";
    }
    Process { id: copyProc }
    Timer { id: copiedReset; interval: 2000; onTriggered: root.copied = false }

    SHero {
        code: 0xF0322; tint: "#8e8e93"
        title: Tr.t("System Report", "Báo cáo hệ thống")
        text: root.sections.length ? Tr.t("Details about this computer's hardware and software.", "Thông tin chi tiết về phần cứng và phần mềm của máy.")
                                   : Tr.t("Collecting information…", "Đang thu thập thông tin…")
    }

    Repeater {
        model: root.sections.filter(s => s.rows.length > 0)
        SGroup {
            required property var modelData
            title: Tr.t(root.titles[modelData.id][0], root.titles[modelData.id][1])
            Repeater {
                model: modelData.rows
                SRow {
                    required property var modelData
                    title: root.label(modelData[0])
                    Text { textFormat: Text.PlainText; text: root.value(modelData[0], modelData[1])
                           width: Math.min(implicitWidth, 400); elide: Text.ElideRight
                           color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 }
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        SButton {
            text: root.copied ? Tr.t("Copied", "Đã copy") : Tr.t("Copy Report", "Copy báo cáo")
            enabled: root.sections.length > 0
            onClicked: {
                copyProc.command = ["wl-copy", "--type", "text/plain", root.asText()];
                copyProc.running = true;
                root.copied = true; copiedReset.restart();
            }
        }
        SButton { text: Tr.t("Refresh", "Làm mới"); enabled: !proc.running; onClicked: proc.running = true }
    }
}
