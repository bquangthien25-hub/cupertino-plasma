pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Máy chủ thông báo (org.freedesktop.Notifications) + lịch sử cho Notification Center.
// Banner chỉ hiện vài giây rồi ẩn, còn thông báo vẫn nằm trong Notification Center
// cho tới khi người dùng xoá (như macOS). Chỉ chạy trong phiên Hyprland.
Singleton {
    id: root

    // Lịch sử: mới nhất trước
    readonly property var history: server.trackedNotifications.values.slice().reverse()
    readonly property int count: history.length
    // Thông báo đang hiện dạng banner (danh sách id)
    property var bannerIds: []
    readonly property var banners: history.filter(n => bannerIds.indexOf(n.id) >= 0)
    // Không làm phiền: vẫn lưu lịch sử, không hiện banner
    property bool dnd: false
    // Thời điểm nhận (id → Date), để hiện "5 phút trước"
    property var receivedAt: ({})
    // Đồng hồ cập nhật nhãn thời gian
    property date now: new Date()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }

    function unbanner(n) { bannerIds = bannerIds.filter(id => id !== n.id) }
    function dismiss(n) { unbanner(n); n.dismiss() }
    function clearAll() {
        bannerIds = [];
        for (const n of server.trackedNotifications.values.slice()) n.dismiss();
    }
    function clearApp(appName) {
        for (const n of server.trackedNotifications.values.slice())
            if ((n.appName || "") === appName) dismiss(n);
    }
    // Bấm vào thông báo: chạy hành động mặc định nếu có
    function activate(n) {
        const def = n.actions.find(a => a.identifier === "default");
        if (def) def.invoke(); else dismiss(n);
    }

    function ago(n) {
        const t = receivedAt[n.id];
        if (!t) return Tr.t("now", "bây giờ");
        const m = Math.floor((now - t) / 60000);
        if (m < 1) return Tr.t("now", "bây giờ");
        if (m < 60) return m + Tr.t("m ago", " phút trước");
        const h = Math.floor(m / 60);
        if (h < 24) return h + Tr.t("h ago", " giờ trước");
        return Qt.formatDate(t, "d/M");
    }

    // Nhóm theo ứng dụng cho Notification Center: [{ app, icon, items: [...] }]
    readonly property var groups: {
        const out = [];
        const idx = {};
        for (const n of history) {
            const key = n.appName || n.desktopEntry || "?";
            if (idx[key] === undefined) { idx[key] = out.length; out.push({ app: key, icon: n.appIcon, items: [] }); }
            out[idx[key]].items.push(n);
        }
        return out;
    }

    // Nội dung thông báo do app/website gửi → coi là KHÔNG tin cậy. Chỉ giữ <b> <i> <u> <br>;
    // bỏ mọi thẻ khác (img, a, font, span…) để Text.StyledText không tải ảnh từ mạng hay mở link.
    function safeBody(s) {
        if (!s) return "";
        const allowed = /^<(\/?)(b|i|u)>$|^<br\s*\/?>$/i;
        return String(s).slice(0, 2000)
            .replace(/<\s*(script|style)[^>]*>[\s\S]*?<\s*\/\s*\1\s*>/gi, "")
            // thẻ hợp lệ khác <b> <i> <u> <br> (img, a, font…, kể cả <b onclick=…>) → bỏ thẻ, giữ chữ
            .replace(/<\/?[a-zA-Z][^<>]*>/g, t => allowed.test(t) ? t.replace(/^<br.*$/i, "<br>") : "")
            // "<" lẻ còn lại (vd. "a < b", thẻ không đóng) → hiện như chữ
            .replace(/<(?!(\/?(b|i|u)|br)>)/gi, "&lt;");
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false   // không cho thông báo nhúng link
        bodyImagesSupported: false       // và ảnh (ảnh từ URL = app/web theo dõi được IP của bạn)
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            const r = Object.assign({}, root.receivedAt); r[n.id] = new Date(); root.receivedAt = r;
            // giữ lại từ trước khi Quickshell nạp lại (keepOnReload): đã hiện banner rồi, không hiện lại
            if (n.lastGeneration) return;
            if ((!root.dnd && Prefs.banners) || n.urgency === NotificationUrgency.Critical)
                root.bannerIds = root.bannerIds.concat([n.id]);
        }
    }
}
