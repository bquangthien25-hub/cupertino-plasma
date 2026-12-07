pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Thời tiết cho widget — nguồn Open-Meteo (mô hình dự báo theo toạ độ, cập nhật 15 phút/lần,
// không cần API key). Trước đây dùng wttr.in: số liệu từ một trạm quan trắc, thường trễ 1 giờ
// trở lên, dự báo theo mốc 3 giờ, và hay lỗi/chậm.
// Vị trí: Prefs.weather (System Settings → Desktop & Dock): tên thành phố → toạ độ qua Open-Meteo
// Geocoding; để trống → vị trí ước lượng theo IP (ipinfo.io); "off" → tắt hẳn, không gửi yêu cầu nào.
Singleton {
    id: root

    readonly property bool enabled: Prefs.weather.toLowerCase() !== "off"
    readonly property string location: enabled ? Prefs.weather.trim() : ""
    onLocationChanged: { ready = false; city = ""; geoKey = ""; Qt.callLater(refresh) }

    property bool ready: false
    property string city: ""
    property int temp: 0
    property int feels: 0
    property int high: 0
    property int low: 0
    property int code: 0            // mã thời tiết WMO
    property string desc: ""
    property bool night: false
    // Dự báo 5 giờ tới: [{ hour: "15", temp: 31, code: 3, night: false }]
    property var hourly: []

    // Toạ độ đã tra (geoKey = vị trí + ngôn ngữ lúc tra; đổi thì tra lại)
    property real lat: 0
    property real lon: 0
    property string geoKey: ""
    readonly property string wantKey: location + "|" + (Tr.vi ? "vi" : "en")
    property double lastOk: 0       // ms; 0 = chưa có số liệu

    // Mã thời tiết WMO (Open-Meteo) → loại
    function kind(c) {
        if (c === 0) return "clear";
        if (c === 1 || c === 2) return "partly";
        if (c === 3) return "cloudy";
        if (c === 45 || c === 48) return "fog";
        if (c >= 95) return "storm";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "snow";
        if (c === 65 || c === 67 || c === 82) return "pour";
        return "rain";   // mưa phùn 51–57, mưa 61–66, mưa rào 80–81
    }
    // Glyph Nerd Font (Material Design)
    function glyph(c, isNight) {
        switch (kind(c)) {
        case "clear":  return isNight ? 0xF0594 : 0xF0599;
        case "partly": return isNight ? 0xF0F31 : 0xF0595;
        case "cloudy": return 0xF0590;
        case "fog":    return 0xF0591;
        case "storm":  return 0xF0593;
        case "snow":   return 0xF0598;
        case "pour":   return 0xF0596;
        default:       return 0xF0597;
        }
    }
    function label(c) {
        switch (kind(c)) {
        case "clear":  return Tr.t("Clear", "Trời quang");
        case "partly": return Tr.t("Partly Cloudy", "Có mây rải rác");
        case "cloudy": return Tr.t("Cloudy", "Nhiều mây");
        case "fog":    return Tr.t("Fog", "Sương mù");
        case "storm":  return Tr.t("Thunderstorms", "Giông bão");
        case "snow":   return Tr.t("Snow", "Tuyết");
        case "pour":   return Tr.t("Heavy Rain", "Mưa to");
        default:       return Tr.t("Rain", "Mưa");
        }
    }

    function refresh() {
        if (!enabled) return;
        if (geoKey !== wantKey) { if (!geo.running) geo.running = true; return }
        if (!proc.running) proc.running = true;
    }
    // Mỗi phút: số liệu cũ hơn 15 phút (hoặc lần trước lỗi, máy vừa thức dậy sau khi ngủ) → tải lại;
    // lỗi thì thử lại sau 2 phút
    property double lastTry: 0
    Timer {
        interval: 60 * 1000; running: root.enabled; repeat: true; triggeredOnStart: true
        onTriggered: {
            const now = Date.now();
            const stale = now - root.lastOk > 15 * 60 * 1000;
            if (stale && now - root.lastTry > (root.lastOk === 0 && root.lastTry === 0 ? 0 : 2 * 60 * 1000)) {
                root.lastTry = now; root.refresh();
            }
        }
    }

    // Tên thành phố → toạ độ (hoặc theo IP khi để trống)
    Process {
        id: geo
        command: root.location === ""
            ? ["curl", "-fsS", "--max-time", "10", "https://ipinfo.io/json"]
            : ["curl", "-fsS", "--max-time", "10", "-G", "https://geocoding-api.open-meteo.com/v1/search",
               "--data-urlencode", "name=" + root.location, "-d", "count=1", "-d", "language=" + (Tr.vi ? "vi" : "en")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    if (root.location === "") {
                        const ll = (j.loc || "").split(",");
                        if (ll.length !== 2) throw "ipinfo: no loc";
                        root.lat = parseFloat(ll[0]); root.lon = parseFloat(ll[1]);
                        root.city = j.city || "";
                    } else {
                        const r = j.results && j.results[0];
                        if (!r) { console.warn("weather: không tìm thấy", root.location); return; }
                        root.lat = r.latitude; root.lon = r.longitude;
                        root.city = r.name || root.location;
                    }
                    root.geoKey = root.wantKey;
                    proc.running = true;
                } catch (e) {
                    console.warn("weather:", e);
                }
            }
        }
    }

    Process {
        id: proc
        command: ["curl", "-fsS", "--max-time", "10",
                  "https://api.open-meteo.com/v1/forecast?latitude=" + root.lat + "&longitude=" + root.lon
                  + "&current=temperature_2m,apparent_temperature,weather_code,is_day"
                  + "&hourly=temperature_2m,weather_code,is_day"
                  + "&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=2"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    const cur = j.current;
                    root.temp = Math.round(cur.temperature_2m);
                    root.feels = Math.round(cur.apparent_temperature);
                    root.code = cur.weather_code;
                    root.night = cur.is_day === 0;
                    root.high = Math.round(j.daily.temperature_2m_max[0]);
                    root.low = Math.round(j.daily.temperature_2m_min[0]);
                    // giờ địa phương dạng "2026-12-07T22:00"; lấy 5 giờ sau giờ hiện tại
                    const h = j.hourly, out = [];
                    for (let i = 0; i < h.time.length && out.length < 5; i++) {
                        if (h.time[i] <= cur.time) continue;
                        out.push({ hour: h.time[i].slice(11, 13), temp: Math.round(h.temperature_2m[i]),
                                   code: h.weather_code[i], night: h.is_day[i] === 0 });
                    }
                    root.hourly = out;
                    root.desc = root.label(root.code);
                    root.lastOk = Date.now();
                    root.ready = true;
                } catch (e) {
                    console.warn("weather:", e);
                }
            }
        }
    }
}
