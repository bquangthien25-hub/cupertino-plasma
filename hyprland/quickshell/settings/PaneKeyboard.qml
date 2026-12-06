import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Bàn phím
Column {
    spacing: 22
    SGroup {
        title: Tr.t("Text Input", "Nhập văn bản")
        SRow { title: Tr.t("Input Sources", "Nguồn nhập"); subtitle: "Fcitx5 · Unikey"
               SButton { text: Tr.t("Edit…", "Sửa…"); onClicked: Quickshell.execDetached(["fcitx5-configtool"]) } }
        SRow { title: Tr.t("Switch input source", "Chuyển nguồn nhập")
               Text { textFormat: Text.PlainText; text: Tr.t("Click E/V in the menu bar", "Bấm E/V trên Menu Bar"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
    }
    SGroup {
        title: Tr.t("Modifier Keys", "Phím bổ trợ")
        footer: Tr.t("Like a Mac keyboard: the key next to Space is Command.", "Giống bàn phím Mac: phím sát Space là Command.")
        SRow { title: "⌘ Command"; Text { textFormat: Text.PlainText; text: Tr.t("Left Alt", "Alt trái"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: "⌥ Option"; Text { textFormat: Text.PlainText; text: "Win / Super"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
    }
    SGroup {
        title: Tr.t("Keyboard Shortcuts", "Phím tắt")
        Repeater {
            model: [
                ["⌘ Space", "Spotlight"], ["⌘ Tab", Tr.t("Switch apps", "Chuyển ứng dụng")], ["⌘ Q", Tr.t("Quit app", "Thoát ứng dụng")],
                ["⌘ H", Tr.t("Hide window", "Ẩn cửa sổ")], ["⌘ ⇧ 3 / 4 / 5", Tr.t("Screenshot", "Chụp màn hình")],
                ["⌃ ↑", "Mission Control"], ["⌃⌘ Q", Tr.t("Lock Screen", "Khoá màn hình")], ["⌥⌘ Esc", "Force Quit"]
            ]
            SRow {
                required property var modelData
                title: modelData[1]
                Text { textFormat: Text.PlainText; text: modelData[0]; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 }
            }
        }
    }
}
