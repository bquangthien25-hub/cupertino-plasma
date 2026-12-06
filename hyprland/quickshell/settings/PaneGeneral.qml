import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Cài đặt chung
Column {
    id: root
    spacing: 22
    function gnome(panel) { Quickshell.execDetached([SysInfo.scripts + "/settings.sh", panel]) }

    SHero {
        code: 0xF0493; tint: "#8e8e93"
        title: Tr.t("General", "Cài đặt chung")
        text: Tr.t("Manage the overall setup and preferences for this computer, such as language, software updates and more.",
                   "Quản lý thiết lập chung của máy: ngôn ngữ, cập nhật phần mềm và hơn thế nữa.")
    }
    SGroup {
        SRow { iconCode: 0xF02FC; iconTint: "#8e8e93"; title: Tr.t("About", "Giới thiệu"); clickable: true; onClicked: ShellState.settingsPane = "about" }
        SRow { iconCode: 0xF06B0; iconTint: "#8e8e93"; title: Tr.t("Software Update", "Cập nhật phần mềm"); clickable: true
               onClicked: Quickshell.execDetached(["gnome-software", "--mode", "updates"]) }
        SRow { iconCode: 0xF02CA; iconTint: "#8e8e93"; title: Tr.t("Storage", "Dung lượng"); subtitle: About.disk !== "" ? About.disk + Tr.t(" available", " còn trống") : ""
               clickable: true; onClicked: Quickshell.execDetached(["baobab"]) }
    }
    SGroup {
        SRow {
            iconCode: 0xF05CA; iconTint: "#8e8e93"
            title: Tr.t("Language", "Ngôn ngữ")
            subtitle: Tr.t("Menu bar, Control Center, widgets…", "Menu Bar, Control Center, widget…")
            SSegmented {
                value: Prefs.lang === "" ? "auto" : Prefs.lang
                options: [
                    { value: "auto", label: Tr.t("Automatic", "Tự động") },
                    { value: "en", label: "English" },
                    { value: "vi", label: "Tiếng Việt" }
                ]
                onPicked: v => Prefs.set("lang", v)
            }
        }
        SRow { iconCode: 0xF0150; iconTint: "#8e8e93"; title: Tr.t("Date & Time", "Ngày & Giờ"); clickable: true; onClicked: root.gnome("system") }
        SRow { iconCode: 0xF0493; iconTint: "#8e8e93"; title: Tr.t("Sharing", "Chia sẻ"); clickable: true; onClicked: root.gnome("sharing") }
        SRow { iconCode: 0xF003B; iconTint: "#8e8e93"; title: Tr.t("Default Apps", "Ứng dụng mặc định"); clickable: true; onClicked: root.gnome("apps") }
    }
}
