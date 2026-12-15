pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

// Đổi chế độ màn hình (độ phân giải / tần số quét) an toàn kiểu macOS / Windows:
// áp dụng ngay, rồi hỏi "Giữ thay đổi?" — không trả lời trong 15 giây thì tự hoàn tác.
// Nếu màn hình không nhận chế độ mới (Hyprland lùi về chế độ khác) thì hoàn tác luôn.
Singleton {
    id: root

    readonly property int timeout: 15
    property bool pending: false       // đang chờ người dùng xác nhận
    property int remaining: 0
    property string failed: ""         // thông báo khi màn hình không nhận chế độ
    property string monName: ""
    property var before: ({})          // { mode, scale } trước khi đổi (undefined = chưa đặt)
    property var want: ({})            // { mode } vừa đặt, để kiểm tra

    // changes: { mode: "WxH@R" | null, scale: "1.5" | null }  (null = về mặc định)
    function apply(name, changes) {
        const key = "monitor." + name;
        if (!pending || monName !== name) {
            before = { mode: SystemConf.values[key + ".mode"], scale: SystemConf.values[key + ".scale"] };
            monName = name;
        }
        failed = "";
        for (const f of ["mode", "scale"]) {
            if (!(f in changes)) continue;
            if (changes[f] === null || changes[f] === undefined) SystemConf.unset(key + "." + f);
            else SystemConf.set(key + "." + f, changes[f]);
        }
        want = changes;
        if (!("mode" in changes)) return;              // chỉ đổi thu phóng: không cần hỏi
        remaining = timeout;
        pending = true;
        tick.restart();
        verify.restart();
    }
    // màn hình tích hợp đang bị hạ tần số vì chạy pin (Cài đặt → Pin → Tiết kiệm điện khi dùng pin)
    function batteryLimited(name) {
        return /^(eDP|LVDS|DSI)/.test(name || "") && !SysInfo.onAC && SystemConf.get("power.battery_saver", "1") !== "0";
    }
    function keep() { pending = false; tick.stop(); verify.stop() }
    function revert() {
        if (!monName) return;
        const key = "monitor." + monName;
        for (const f of ["mode", "scale"]) {
            const v = before[f];
            if (v === undefined) SystemConf.unset(key + "." + f); else SystemConf.set(key + "." + f, v);
        }
        keep();
    }

    Timer {
        id: tick
        interval: 1000; repeat: true
        onTriggered: { root.remaining -= 1; if (root.remaining <= 0) root.revert() }
    }
    // đọc lại thông số thật: Hyprland lùi về chế độ khác nghĩa là màn hình không hỗ trợ
    Timer { id: verify; interval: 1800; onTriggered: { Hyprland.refreshMonitors(); check.restart() } }
    Timer {
        id: check
        interval: 400
        onTriggered: {
            const m = Hyprland.monitors.values.find(x => x.name === root.monName);
            const o = m ? (m.lastIpcObject || {}) : {};
            const g = /^(\d+)x(\d+)@([\d.]+)$/.exec(root.want.mode || "");
            if (!root.pending || !g || !o.width) return;
            // chạy pin + Tiết kiệm điện: màn hình tích hợp cố ý chạy ~60 Hz (hypr/conf/power.lua) → chỉ so độ phân giải
            const rateOk = Math.abs((o.refreshRate || 0) - +g[3]) <= 1.5 || root.batteryLimited(root.monName);
            if (o.width !== +g[1] || o.height !== +g[2] || !rateOk) {
                root.revert();
                root.failed = Tr.t("This display can't use ", "Màn hình này không dùng được ") + g[1] + " × " + g[2] + " @ " + Math.round(+g[3]) + " Hz";
                clearFail.restart();
            }
        }
    }
    Timer { id: clearFail; interval: 6000; onTriggered: root.failed = "" }
}
