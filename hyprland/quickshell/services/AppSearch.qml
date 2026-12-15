pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tìm ứng dụng (.desktop) có chấm điểm: khớp đầu tên > khớp đầu từ > chứa > khớp mờ (subsequence).
Singleton {
    id: root
    // ── App của phiên KDE Plasma (máy cài cả hai bản) ──
    // Thành phần hệ thống của Plasma không chạy đúng ngoài Plasma và trùng với thứ phiên
    // Hyprland đã có (System Settings, App Store, Dock…) → luôn ẩn. App KDE trùng với app
    // trong bộ ứng dụng kiểu macOS cũng ẩn. App KDE độc lập (Krita, Kdenlive…) vẫn hiện.
    // Settings › Màn hình nền & Dock › "Hiện app của KDE Plasma" để hiện tất cả.
    readonly property var kdeSystem: [
        "kdesystemsettings", "systemsettings", "kvantummanager", "crystal-dock", "kbd-layout-viewer5",
        "org.kde.discover", "org.kde.plasma-systemmonitor", "org.kde.kinfocenter", "org.kde.kmenuedit",
        "org.kde.khelpcenter", "org.kde.kwalletmanager", "org.kde.kdebugsettings", "org.kde.drkonqi.coredump.gui",
        "org.kde.kjournaldbrowser", "org.kde.kdeconnect.nonplasma", "org.kde.akonadiimportwizard",
        "org.kde.pimdataexporter", "org.kde.contactprintthemeeditor", "org.kde.contactthemeeditor",
        "org.kde.headerthemeeditor", "org.kde.kwatchgnupg", "org.kde.sieveeditor", "org.kde.ktnef",
        "org.kde.kmouth", "org.kde.kfind", "org.kde.partitionmanager", "org.kde.spectacle",
        "org.kde.plasmashell", "org.kde.kuserfeedback-console", "org.kde.klipper"
    ]
    // App KDE độc lập, không có app tương đương trong bộ app kiểu macOS → vẫn hiện
    readonly property var kdeKeep: [
        "org.kde.krita", "org.kde.kdenlive", "org.kde.digikam", "org.kde.showfoto", "org.kde.k3b",
        "org.kde.ktorrent", "org.kde.kdeconnect.app", "org.kde.kdeconnect.sms", "org.kde.kleopatra",
        "org.kde.neochat", "org.kde.krdc", "org.kde.krfb", "org.kde.kolourpaint", "org.kde.kmahjongg",
        "org.kde.kmines", "org.kde.kpat", "org.kde.qrca", "org.kde.skanpage", "org.kde.krusader",
        "org.kde.labplot", "org.kde.kstars", "org.kde.marble", "org.kde.kalzium", "org.kde.okteta",
        "org.kde.kdevelop", "org.kde.kate", "org.kde.tokodon", "org.kde.akregator"
    ]
    function isKdeHidden(e) {
        const id = (e.id || "").replace(/\.desktop$/, "");
        if (kdeSystem.includes(id)) return true;
        return !Prefs.showKdeApps && id.startsWith("org.kde.") && !kdeKeep.includes(id);
    }

    // App không dành cho desktop này (OnlyShowIn / NotShowIn) — Quickshell không tự lọc
    // (scripts/desktop-filter.py; chạy lại khi danh sách app đổi)
    property var notHere: ({})
    function refreshFilter() { if (!filterProc.running) filterProc.running = true; else filterPending = true }
    property bool filterPending: false
    Process {
        id: filterProc
        command: [Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts/desktop-filter.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) if (l.trim() !== "") m[l.trim()] = true;
                root.notHere = m;
            }
        }
        onExited: if (root.filterPending) { root.filterPending = false; running = true }
    }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { root.refreshFilter() } }
    Component.onCompleted: refreshFilter()

    function entryId(e) { return (e && e.id ? e.id : "").replace(/\.desktop$/, "") }

    readonly property var all: {
        const out = [], names = {};
        const list = DesktopEntries.applications.values
            .filter(e => e && !e.noDisplay && !isKdeHidden(e) && !notHere[entryId(e)])
            .slice().sort((a, b) => a.name.localeCompare(b.name));
        for (const e of list) {
            // cùng tên + cùng icon = cùng một app cài hai kiểu (RPM + Flatpak…) → chỉ hiện một
            const k = (e.name || "").toLowerCase() + "\n" + (e.icon || "");
            if (names[k]) continue;
            names[k] = true;
            out.push(e);
        }
        return out;
    }

    // ── Thư mục "Khác" của Launchpad (như macOS): công cụ hệ thống, cài đặt phụ, terminal… ──
    // Nhận theo Categories của .desktop, không cần danh sách app. App chính dù có Category
    // System vẫn ở ngoài (Cài đặt, App Store, Finder, máy ảo).
    readonly property var otherCategories: [
        "System", "Settings", "DesktopSettings", "HardwareSettings", "Monitor", "Filesystem",
        "TerminalEmulator", "Archiving", "Compression", "PackageManager", "ConsoleOnly",
        "Documentation", "X-GNOME-Utilities", "Accessibility"
    ]
    readonly property var otherIds: [
        "org.gnome.Characters", "org.gnome.font-viewer", "org.gnome.SimpleScan", "org.gnome.Logs"
    ]
    readonly property var keepOutside: [
        "org.gnome.Settings", "org.gnome.Software", "org.gnome.Nautilus", "macland",
        "virtualbox", "vmware-workstation", "org.gnome.Boxes", "virt-manager", "org.gnome.Calculator"
    ]
    function isOther(e) {
        const id = entryId(e);
        if (keepOutside.includes(id)) return false;
        if (otherIds.includes(id)) return true;
        const cats = e.categories || [];
        for (const c of cats) if (otherCategories.includes(c)) return true;
        return false;
    }
    readonly property var otherApps: all.filter(e => isOther(e))
    readonly property var mainApps: all.filter(e => !isOther(e))

    // Tên kiểu macOS mà Dock / menu dùng (Finder, App Store…) → tìm bằng tên đó cũng ra app
    readonly property var aliases: ({
        "org.gnome.Nautilus": ["finder"], "org.gnome.Software": ["app store"], "kitty": ["terminal"], "org.gnome.Ptyxis": ["terminal"],
        "org.gnome.Settings": ["system settings", "system preferences", "cài đặt"],
        "org.gnome.Loupe": ["photos", "preview", "ảnh"], "org.gnome.TextEditor": ["notes", "textedit", "ghi chú"],
        "org.mozilla.Thunderbird": ["mail"], "net.thunderbird.Thunderbird": ["mail"], "org.gnome.Geary": ["mail"],
        "org.gnome.Papers": ["preview", "pdf"], "org.gnome.SystemMonitor": ["activity monitor"],
        "org.gnome.Calendar": ["lịch"], "org.gnome.Contacts": ["danh bạ"], "org.gnome.Maps": ["bản đồ"]
    })
    function score(e, q) {
        const name = (e.name || "").toLowerCase();
        if (name === q) return 1000;
        const al = aliases[(e.id || "").replace(/\.desktop$/, "")];
        if (al) {
            if (al.includes(q)) return 950;
            if (al.some(a => a.startsWith(q))) return 750;
        }
        if (name.startsWith(q)) return 800 - name.length;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 600 - name.length;
        if (name.includes(q)) return 400 - name.length;
        const extra = [e.genericName || "", (e.keywords || []).join(" "), e.id || "", e.comment || ""].join(" ").toLowerCase();
        if (extra.includes(q)) return 200;
        // subsequence
        let i = 0;
        for (const ch of name) if (ch === q[i]) i++;
        if (i === q.length) return 100 - name.length;
        return -1;
    }
    function query(text, limit) {
        const q = text.trim().toLowerCase();
        if (q === "") return [];
        return all.map(e => ({ e: e, s: score(e, q) }))
            .filter(x => x.s >= 0)
            .sort((a, b) => b.s - a.s)
            .slice(0, limit || 8)
            .map(x => x.e);
    }
}
