import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Màn hình khoá
Column {
    spacing: 22
    SHero {
        code: 0xF033E; tint: "#48484a"
        title: Tr.t("Lock Screen", "Màn hình khoá")
        text: Tr.t("The screen locks after a period of inactivity (hypridle) and before sleep.", "Màn hình tự khoá sau một lúc không dùng (hypridle) và trước khi ngủ.")
    }
    SGroup {
        SRow { title: Tr.t("Lock Screen Now", "Khoá màn hình ngay"); subtitle: "Super + L"
               SButton { text: Tr.t("Lock", "Khoá"); onClicked: Quickshell.execDetached(["sh", "-c", "pidof hyprlock || hyprlock"]) } }
        SRow { title: Tr.t("Require password after screen saver begins", "Yêu cầu mật khẩu khi màn hình khoá")
               Text { textFormat: Text.PlainText; text: Tr.t("Immediately", "Ngay lập tức"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Edit idle timeouts…", "Sửa thời gian chờ…"); clickable: true
               onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/.config/hypr/hypridle.conf"]) }
    }
}
