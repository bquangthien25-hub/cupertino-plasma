import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// System Settings → Màn hình khoá
// Thời gian chờ: system.conf idle.* (giây, 0 = không bao giờ) → scripts/idle-config.sh sinh
// cấu hình hypridle và khởi động lại nó — áp dụng ngay, không cần sửa file tay.
Column {
    id: pane
    spacing: 22

    function mins(n) { return n === 0 ? Tr.t("Never", "Không bao giờ")
                       : n < 60 ? Tr.t(n + " sec", n + " giây")
                       : n < 3600 ? Tr.t((n / 60) + " min", (n / 60) + " phút")
                       : Tr.t((n / 3600) + (n === 3600 ? " hour" : " hours"), (n / 3600) + " giờ") }
    function opts(list, cur) {
        const l = list.indexOf(cur) < 0 ? list.concat([cur]).sort((a, b) => (a || 1e9) - (b || 1e9)) : list;
        return l.map(n => ({ value: n, label: mins(n) }));
    }
    readonly property int dim: SystemConf.getNum("idle.dim", 180)
    readonly property int lock: SystemConf.getNum("idle.lock", 300)
    readonly property int display: SystemConf.getNum("idle.display", 420)
    readonly property int sleep: SystemConf.getNum("idle.sleep", 900)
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
    }
    SGroup {
        SRow { title: Tr.t("Dim the display after", "Giảm sáng màn hình sau")
               SSelect { value: pane.dim; options: pane.opts([0, 60, 120, 180, 300, 600, 900, 1800], pane.dim)
                         onPicked: v => SystemConf.set("idle.dim", v) } }
        SRow { title: Tr.t("Lock the screen after", "Khoá màn hình sau")
               subtitle: Tr.t("Also locks before sleep", "Luôn khoá trước khi ngủ")
               SSelect { value: pane.lock; options: pane.opts([0, 60, 120, 180, 300, 600, 900, 1800, 3600], pane.lock)
                         onPicked: v => SystemConf.set("idle.lock", v) } }
        SRow { title: Tr.t("Turn display off after", "Tắt màn hình sau")
               SSelect { value: pane.display; options: pane.opts([0, 60, 120, 300, 420, 600, 900, 1800, 3600], pane.display)
                         onPicked: v => SystemConf.set("idle.display", v) } }
        SRow { title: Tr.t("Sleep on battery after", "Ngủ khi dùng pin sau")
               subtitle: Tr.t("Never sleeps automatically on power adapter", "Cắm sạc thì không tự ngủ")
               SSelect { value: pane.sleep; options: pane.opts([0, 300, 600, 900, 1800, 3600, 7200], pane.sleep)
                         onPicked: v => SystemConf.set("idle.sleep", v) } }
        SRow { title: Tr.t("Restore defaults", "Khôi phục mặc định"); subtitle: Tr.t("3 min · 5 min · 7 min · 15 min", "3 phút · 5 phút · 7 phút · 15 phút")
               SButton { text: Tr.t("Restore", "Khôi phục")
                         onClicked: ["idle.dim", "idle.lock", "idle.display", "idle.sleep"].forEach(k => SystemConf.unset(k)) } }
    }
}
