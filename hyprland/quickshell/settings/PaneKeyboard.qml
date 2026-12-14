import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Bàn phím, bố cục như macOS: lặp phím ở trang chính; "Phím tắt…" và "Nguồn nhập…"
// (gõ tiếng Việt / Unikey) mở bảng riêng: KeyboardShortcutsSheet.qml, InputSourcesSheet.qml.
Column {
    id: root
    spacing: 22

    readonly property real rate: SystemConf.getNum("input.repeat_rate", 35)      // 10..80 lần/giây
    readonly property real delay: SystemConf.getNum("input.repeat_delay", 300)   // 150..1000 ms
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

    // Tóm tắt nguồn nhập (đọc từ fcitx5)
    property var ime: ({ running: false, unikey: {} })
    Process {
        running: true
        command: [SysInfo.scripts + "/ime-settings.py", "get"]
        stdout: StdioCollector { onStreamFinished: { try { root.ime = JSON.parse(text) } catch (e) {} } }
    }
    Connections {   // đóng bảng Nguồn nhập thì đọc lại
        target: ShellState
        function onSettingsSheetChanged() { if (ShellState.settingsSheet === "") imeReload.running = true }
    }
    Process {
        id: imeReload
        command: [SysInfo.scripts + "/ime-settings.py", "get"]
        stdout: StdioCollector { onStreamFinished: { try { root.ime = JSON.parse(text) } catch (e) {} } }
    }
    SGroup {
        SRow {
            title: Tr.t("Keyboard Shortcuts", "Phím tắt")
            subtitle: Tr.t("Spotlight, screenshots, Launchpad and more", "Spotlight, chụp màn hình, Launchpad…")
            SButton { text: Tr.t("Keyboard Shortcuts…", "Phím tắt…"); onClicked: ShellState.openSheet("keyboard-shortcuts", "") }
        }
    }
    SGroup {
        title: Tr.t("Text Input", "Nhập văn bản")
        SRow {
            title: Tr.t("Input Sources", "Nguồn nhập")
            subtitle: root.ime.running
                      ? Tr.t("English, Vietnamese", "Tiếng Anh, tiếng Việt") + " (" + ((root.ime.unikey || {}).InputMethod || "Telex") + ")"
                      : Tr.t("English", "Tiếng Anh")
            SButton { text: Tr.t("Edit…", "Sửa…"); onClicked: ShellState.openSheet("input-sources", "") }
        }
    }
}
