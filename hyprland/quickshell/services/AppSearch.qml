pragma Singleton
import QtQuick
import Quickshell

// Tìm ứng dụng (.desktop) có chấm điểm: khớp đầu tên > khớp đầu từ > chứa > khớp mờ (subsequence).
Singleton {
    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .slice().sort((a, b) => a.name.localeCompare(b.name))

    function score(e, q) {
        const name = (e.name || "").toLowerCase();
        if (name === q) return 1000;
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
