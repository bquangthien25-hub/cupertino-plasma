import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Giới thiệu (như "About This Mac")
Column {
    id: root
    spacing: 22
    Component.onCompleted: About.load()

    Column {
        width: parent.width
        spacing: 6
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; code: 0xF0322; size: 110; color: Theme.fg(0.85) }
        Text { textFormat: Text.PlainText; anchors.horizontalCenter: parent.horizontalCenter; text: About.model || About.host; color: Theme.text; font.family: Theme.font; font.pixelSize: 22; font.weight: Font.Bold }
        Text { textFormat: Text.PlainText; anchors.horizontalCenter: parent.horizontalCenter; text: About.os; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 }
    }
    SGroup {
        SRow { title: Tr.t("Name", "Tên"); Text { textFormat: Text.PlainText; text: About.host; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Chip", "Chip"); Text { textFormat: Text.PlainText; text: About.cpu; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; width: Math.min(implicitWidth, 380); elide: Text.ElideRight } }
        Repeater {
            model: About.gpu === "" ? [] : About.gpu.split("|")
            SRow { required property var modelData; required property int index
                   title: index === 0 ? Tr.t("Graphics", "Đồ hoạ") : ""
                   Text { textFormat: Text.PlainText; text: modelData; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; width: Math.min(implicitWidth, 380); elide: Text.ElideRight } }
        }
        SRow { title: Tr.t("Memory", "Bộ nhớ"); Text { textFormat: Text.PlainText; text: About.memory; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: Tr.t("Storage", "Dung lượng"); Text { textFormat: Text.PlainText; text: About.disk; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
    }
    SGroup {
        title: Tr.t("Software", "Phần mềm")
        SRow { title: Tr.t("Operating System", "Hệ điều hành"); Text { textFormat: Text.PlainText; text: About.os; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: "Kernel"; Text { textFormat: Text.PlainText; text: About.kernel; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: "Hyprland"; Text { textFormat: Text.PlainText; text: About.hyprland; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
        SRow { title: "Cupertino Plasma"; Text { textFormat: Text.PlainText; text: About.cupertino || "—"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13 } }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        SButton { text: Tr.t("System Report…", "Báo cáo hệ thống…"); onClicked: Quickshell.execDetached(["kitty", "--class", "about-this-mac", "--hold", "fastfetch"]) }
        SButton { text: "GitHub…"; onClicked: Qt.openUrlExternally("https://github.com/bquangthien25-hub/cupertino-plasma") }
    }
    // Trình cài đặt có giao diện (setup.sh): cập nhật, đổi sang bản KDE, gỡ
    SButton {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Tr.t("Update, Switch Edition or Remove…", "Cập nhật, đổi bản hoặc gỡ…")
        onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/cupertino-plasma/setup.sh"])
    }
}
