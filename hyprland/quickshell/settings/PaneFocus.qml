import QtQuick
import qs
import qs.components
import qs.services

// System Settings → Tập trung
Column {
    spacing: 22
    SHero {
        code: 0xF0594; tint: "#5e5ce6"
        title: Tr.t("Focus", "Tập trung")
        text: Tr.t("Silence notification banners. Notifications are still kept in Notification Center; urgent ones still appear.",
                   "Tắt banner thông báo. Thông báo vẫn được lưu trong Notification Center; thông báo khẩn vẫn hiện.")
    }
    SGroup {
        SRow {
            iconCode: 0xF0594; iconTint: "#5e5ce6"
            title: Tr.t("Do Not Disturb", "Không làm phiền")
            MacSwitch { checked: Notifs.dnd; onToggled: v => Notifs.dnd = v }
        }
    }
}
