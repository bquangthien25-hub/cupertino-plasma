pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// App mới cài (dnf, Flatpak, trình cài .bundle…) như macOS: báo "Đã thêm vào Launchpad" và gắn chấm xanh
// trong Launchpad cho tới khi mở app lần đầu. Danh sách app đã biết lưu ở ~/.config/cupertino-plasma/apps-seen.json.
Singleton {
    id: root

    property var known: ({})        // id → true: app đã có từ trước
    property var fresh: ({})        // id → thời điểm phát hiện: app mới, chưa mở lần nào
    property bool ready: false      // đã đọc file (hoặc tạo mốc lần đầu)

    function isNew(id) { return !!fresh[id] }
    function seen(id) {
        if (!fresh[id]) return;
        const f = Object.assign({}, fresh); delete f[id]; fresh = f;
        save();
    }

    readonly property var ids: DesktopEntries.applications.values.filter(e => e && e.id && !e.noDisplay).map(e => e.id)
    onIdsChanged: if (ready) settle.restart()
    // gói cài kéo theo nhiều .desktop một lúc: chờ yên 3 giây rồi mới so
    Timer {
        id: settle
        interval: 3000
        onTriggered: {
            // app đã gỡ: bỏ chấm "mới"
            const gone = Object.keys(root.fresh).filter(id => !root.ids.includes(id));
            if (gone.length > 0) { const f = Object.assign({}, root.fresh); for (const id of gone) delete f[id]; root.fresh = f; root.save(); }
            const added = root.ids.filter(id => !root.known[id]);
            if (added.length === 0) return;
            const k = Object.assign({}, root.known), f = Object.assign({}, root.fresh), now = Date.now();
            for (const id of added) { k[id] = true; if (!id.startsWith("appimage-")) f[id] = now; }
            root.known = k; root.fresh = f;
            root.save();
            const shown = added.filter(id => !id.startsWith("appimage-"))   // AppImage tự báo khi cài
                               .map(id => DesktopEntries.byId(id)).filter(e => e);
            if (shown.length > 0) root.announce(shown);
        }
    }
    function announce(list) {
        const names = list.map(e => e.name);
        const body = names.length <= 3 ? names.join(", ")
                   : names.slice(0, 2).join(", ") + Tr.t(" and " + (names.length - 2) + " more", " và " + (names.length - 2) + " app khác");
        const icon = Quickshell.iconPath(list[0].icon, "application-x-executable");
        Quickshell.execDetached(["sh", "-c",
            'a=$(timeout 300 notify-send -a Launchpad -i "$1" -A show="$4" "$2" "$3" 2>/dev/null); '
            + '[ "$a" = show ] && quickshell ipc call launchpad toggle',
            "sh", icon, Tr.t("Added to Launchpad", "Đã thêm vào Launchpad"), body, Tr.t("Show", "Xem")]);
    }

    function save() {
        file.setText(JSON.stringify({ known: Object.keys(known).sort(), fresh: fresh }));
    }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/apps-seen.json"
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const d = JSON.parse(text());
                const k = {};
                for (const id of (d.known || [])) k[id] = true;
                root.known = k; root.fresh = d.fresh || {};
                root.ready = true;
                settle.restart();      // app cài lúc shell không chạy
            } catch (e) { firstRun.restart() }
        }
        onLoadFailed: firstRun.restart()
    }
    // Lần đầu: mọi app đang có coi như đã biết (không báo hàng loạt); chờ danh sách .desktop nạp xong
    Timer {
        id: firstRun
        interval: 6000
        onTriggered: {
            const k = {};
            for (const id of root.ids) k[id] = true;
            root.known = k; root.fresh = {};
            root.ready = true;
            root.save();
        }
    }
}
