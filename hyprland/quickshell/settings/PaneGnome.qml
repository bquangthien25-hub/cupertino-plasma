import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// Mục chưa có giao diện riêng: mở thẳng mục tương ứng trong GNOME Settings.
Column {
    id: root
    property string gnomePanel: ""
    spacing: 22
    SHero {
        code: 0xF0493; tint: "#8e8e93"
        title: Tr.t("Opens in GNOME Settings", "Mở trong GNOME Settings")
        text: Tr.t("This section uses GNOME Settings, which has the full set of options.", "Mục này dùng GNOME Settings, nơi có đầy đủ tuỳ chọn.")
    }
    SButton {
        primary: true
        text: Tr.t("Open…", "Mở…")
        onClicked: Quickshell.execDetached([SysInfo.scripts + "/settings.sh", root.gnomePanel])
    }
}
