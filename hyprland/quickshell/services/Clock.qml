pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Dữ liệu của app Đồng hồ (components/ClockApp.qml) và widget Báo thức: giờ thế giới, báo thức,
// bấm giờ, hẹn giờ. Chạy cả khi cửa sổ Đồng hồ đóng, để báo thức / hẹn giờ vẫn reo.
// Lưu ở ~/.config/cupertino-plasma/clock.json (thành phố, báo thức). Hẹn giờ và bấm giờ chỉ trong phiên.
Singleton {
    id: root

    readonly property string file: Quickshell.env("HOME") + "/.config/cupertino-plasma/clock.json"
    property var cities: ["Asia/Ho_Chi_Minh", "Asia/Tokyo", "Europe/London", "America/New_York"]
    property var alarms: []        // [{ id, h, m, label, on, days: [0..6] (0 = CN; rỗng = một lần) }]
    property bool loaded: false

    FileView {
        id: store
        path: root.file
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (Array.isArray(d.cities)) root.cities = d.cities;
                if (Array.isArray(d.alarms)) root.alarms = d.alarms;
            } catch (e) {}
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }
    function save() {
        Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.config/cupertino-plasma"]);
        store.setText(JSON.stringify({ cities: cities, alarms: alarms }, null, 1));
    }

    // ── Giờ thế giới: độ lệch múi giờ (giây) từ scripts/tzoffsets.py, làm mới mỗi giờ ──
    property var offsets: ({})
    Process {
        id: tzProc
        command: [Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts/tzoffsets.py"].concat(root.cities)
        stdout: StdioCollector { onStreamFinished: { try { root.offsets = JSON.parse(text) } catch (e) {} } }
    }
    Timer { interval: 3600 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: tzProc.running = true }
    onCitiesChanged: tzProc.running = true
    function cityTime(zone, now) {   // Date "giả" mang giờ của múi giờ đó (dùng getHours… để hiển thị)
        const off = offsets[zone], local = offsets.local;
        if (off === undefined || local === undefined) return now;
        return new Date(now.getTime() + (off - local) * 1000);
    }
    function addCity(zone) { if (!cities.includes(zone)) { cities = cities.concat([zone]); save() } }
    function removeCity(zone) { cities = cities.filter(z => z !== zone); save() }

    // ── Đồng hồ chung: mỗi giây (báo thức, hẹn giờ) ──
    property date now: new Date()
    Timer {
        interval: 250; running: true; repeat: true
        onTriggered: {
            const d = new Date();
            if (d.getSeconds() !== root.now.getSeconds() || d.getMinutes() !== root.now.getMinutes()) {
                const minuteChanged = d.getMinutes() !== root.now.getMinutes();
                root.now = d;
                if (minuteChanged) root.checkAlarms(d);
            }
            root.tickTimers(d.getTime());
        }
    }

    // ── Báo thức ──
    function addAlarm(h, m, label, days) {
        alarms = alarms.concat([{ id: Date.now(), h: h, m: m, label: label || "", on: true, days: days || [] }]);
        save();
    }
    function updateAlarm(id, changes) { alarms = alarms.map(a => a.id === id ? Object.assign({}, a, changes) : a); save() }
    function removeAlarm(id) { alarms = alarms.filter(a => a.id !== id); save() }
    function checkAlarms(d) {
        for (const a of alarms) {
            if (!a.on || a.h !== d.getHours() || a.m !== d.getMinutes()) continue;
            if (a.days.length > 0 && !a.days.includes(d.getDay())) continue;
            if (a.days.length === 0) updateAlarm(a.id, { on: false });   // báo một lần
            ring(a.label || Tr.t("Alarm", "Báo thức"), true);
        }
    }
    function nextAlarm() {   // báo thức bật gần nhất (cho widget)
        let best = null, bestIn = 1e9;
        const n = now, cur = n.getDay() * 1440 + n.getHours() * 60 + n.getMinutes();
        for (const a of alarms) {
            if (!a.on) continue;
            for (let k = 0; k < 7; k++) {
                const day = (n.getDay() + k) % 7;
                if (a.days.length > 0 && !a.days.includes(day)) continue;
                let t = ((n.getDay() + k) * 1440 + a.h * 60 + a.m) - cur;
                if (t <= 0) continue;
                if (t < bestIn) { bestIn = t; best = a; }
                break;
            }
        }
        return best ? { alarm: best, minutes: bestIn } : null;
    }

    // ── Chuông: hiện thông báo lớn (AlarmAlert) và phát lặp tới khi bấm Dừng ──
    property string ringing: ""            // nội dung đang reo ("" = không)
    property bool ringingSnooze: false     // báo thức thì có Báo lại; hẹn giờ thì không
    Process {
        id: sound
        // pw-play chạy nền + wait để Dừng (SIGTERM) tắt tiếng ngay, không phát nốt
        command: ["sh", "-c", "f=/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga; "
                  + "P=$(command -v pw-play || command -v paplay) || exit 0; p=; trap 'kill $p 2>/dev/null; exit 0' TERM INT; "
                  + "for i in $(seq 60); do \"$P\" \"$f\" & p=$!; wait $p; sleep 0.4; done"]
    }
    function ring(text, snooze) {
        ringing = text;
        ringingSnooze = snooze;
        sound.running = false;
        sound.running = true;
    }
    function stopRing() { ringing = ""; sound.running = false }
    function snooze() {
        const label = ringing;
        stopRing();
        snoozeTimer.label = label;
        snoozeTimer.restart();
    }
    Timer { id: snoozeTimer; property string label: ""; interval: 9 * 60 * 1000; onTriggered: root.ring(label, true) }

    // ── Hẹn giờ ──
    property var timers: []      // [{ id, total (ms), end (ms epoch), left (ms, khi tạm dừng), paused, label }]
    property real tick: 0
    function addTimer(ms, label) {
        timers = timers.concat([{ id: Date.now(), total: ms, end: Date.now() + ms, left: ms, paused: false, label: label || "" }]);
    }
    function timerLeft(t) { return t.paused ? t.left : Math.max(0, t.end - tick) }
    function pauseTimer(id) {
        timers = timers.map(t => t.id !== id ? t : (t.paused ? Object.assign({}, t, { paused: false, end: Date.now() + t.left })
                                                            : Object.assign({}, t, { paused: true, left: Math.max(0, t.end - Date.now()) })));
    }
    function removeTimer(id) { timers = timers.filter(t => t.id !== id) }
    function tickTimers(ms) {
        tick = ms;
        for (const t of timers) {
            if (!t.paused && t.end <= ms) {
                removeTimer(t.id);
                ring(t.label || Tr.t("Timer", "Hẹn giờ"), false);
            }
        }
    }

    // ── Bấm giờ ──
    property bool swRunning: false
    property real swStart: 0        // thời điểm bắt đầu đoạn đang chạy
    property real swBase: 0         // thời gian đã cộng dồn trước đó
    property var laps: []           // ms từng vòng, vòng mới nhất trước
    readonly property real swElapsed: swBase + (swRunning ? Math.max(0, tick - swStart) : 0)
    function swToggle() {
        if (swRunning) { swBase += Date.now() - swStart; swRunning = false; }
        else { swStart = Date.now(); swRunning = true; }
    }
    function swLapOrReset() {
        if (swRunning) {
            const done = laps.reduce((a, b) => a + b, 0);
            laps = [swElapsed - done].concat(laps);
        } else { swBase = 0; laps = []; }
    }
}
