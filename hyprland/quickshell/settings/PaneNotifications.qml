import QtQuick
import qs
import qs.components
import qs.services

// System Settings → Thông báo
Column {
    id: root
    spacing: 22
    SHero {
        code: 0xF009A; tint: "#ff3b30"
        title: Tr.t("Notifications", "Thông báo")
        text: Tr.t("Banners appear in the top-right corner and stay in Notification Center (click the clock) until you clear them.",
                   "Banner hiện ở góc trên bên phải và được giữ trong Notification Center (bấm vào đồng hồ) cho tới khi bạn xoá.")
    }
    SGroup {
        SRow {
            title: Tr.t("Show banners", "Hiện banner")
            MacSwitch { checked: Prefs.banners; onToggled: v => Prefs.set("banners", v ? "on" : "off") }
        }
        SRow {
            title: Tr.t("Focus (Do Not Disturb)", "Tập trung (Không làm phiền)")
            MacSwitch { checked: Notifs.dnd; onToggled: v => Notifs.dnd = v }
        }
    }
    SGroup {
        title: Tr.t("Application Notifications", "Thông báo của ứng dụng")
        footer: Notifs.count > 0 ? "" : Tr.t("Apps appear here after they send a notification.", "Ứng dụng sẽ hiện ở đây sau khi gửi thông báo.")
        Repeater {
            model: Notifs.groups
            SRow {
                required property var modelData
                title: modelData.app
                subtitle: modelData.items.length + Tr.t(" in Notification Center", " trong Notification Center")
                SButton { text: Tr.t("Clear", "Xoá"); onClicked: Notifs.clearApp(modelData.app) }
            }
        }
    }
}
