pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Thời tiết cho widget (nguồn: wttr.in, không cần API key; 30 phút cập nhật một lần).
// Vị trí: CUPERTINO_WEATHER=<tên thành phố> trong ~/.config/cupertino-plasma/hyprland.env,
// để trống = wttr.in tự đoán theo địa chỉ IP. CUPERTINO_WEATHER=off: tắt hẳn (không gửi
// yêu cầu nào ra ngoài, widget thời tiết bị ẩn).
Singleton {
    id: root

    // Prefs.weather: "" = theo IP · tên thành phố · "off" (System Settings → Desktop & Dock)
    readonly property bool enabled: Prefs.weather.toLowerCase() !== "off"
    readonly property string location: enabled ? Prefs.weather : ""
    onLocationChanged: { ready = false; city = ""; Qt.callLater(refresh) }

    property bool ready: false
    property string city: ""
    property int temp: 0
    property int feels: 0
    property int high: 0
    property int low: 0
    property int code: 113
    property string desc: ""
    property bool night: false
    // Dự báo vài giờ tới: [{ hour: "15", temp: 31, code: 116 }]
    property var hourly: []

    // Mã thời tiết WWO của wttr.in → loại
    function kind(c) {
        if (c === 113) return "clear";
        if (c === 116) return "partly";
        if (c === 119 || c === 122) return "cloudy";
        if ([143, 248, 260].includes(c)) return "fog";
        if ([200, 386, 389, 392, 395].includes(c)) return "storm";
        if ([179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c)) return "snow";
        if ([299, 302, 305, 308, 356, 359].includes(c)) return "pour";
        return "rain";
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

    function refresh() { if (enabled && !proc.running) proc.running = true }
    Timer { interval: 30 * 60 * 1000; running: root.enabled; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    Process {
        id: proc
        command: ["curl", "-fsS", "--max-time", "10", "-H", "Accept-Language: " + (Tr.vi ? "vi" : "en"),
                  "https://wttr.in/" + encodeURIComponent(root.location) + "?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    const cur = j.current_condition[0];
                    const today = j.weather[0];
                    root.temp = parseInt(cur.temp_C);
                    root.feels = parseInt(cur.FeelsLikeC);
                    root.code = parseInt(cur.weatherCode);
                    root.high = parseInt(today.maxtempC);
                    root.low = parseInt(today.mintempC);
                    const area = j.nearest_area && j.nearest_area[0];
                    root.city = root.location !== "" ? root.location
                        : (area && area.areaName[0] ? area.areaName[0].value : "");
                    // Ngày/đêm theo giờ mặt trời mọc/lặn hôm nay ("06:01 AM")
                    const astro = today.astronomy[0];
                    const toMin = s => { const m = s.match(/(\d+):(\d+)\s*(AM|PM)/); if (!m) return -1;
                        let h = parseInt(m[1]) % 12; if (m[3] === "PM") h += 12; return h * 60 + parseInt(m[2]); };
                    const nowD = new Date(); const nowMin = nowD.getHours() * 60 + nowD.getMinutes();
                    root.night = nowMin < toMin(astro.sunrise) || nowMin > toMin(astro.sunset);
                    // 5 mốc 3 giờ tiếp theo (hôm nay rồi sang mai)
                    const slots = [];
                    for (const d of j.weather.slice(0, 2))
                        for (const h of d.hourly) slots.push({ day: d.date, t: parseInt(h.time) / 100, temp: parseInt(h.tempC), code: parseInt(h.weatherCode) });
                    const todayStr = today.date;
                    root.hourly = slots.filter(s => s.day !== todayStr || s.t * 60 > nowMin)
                        .slice(0, 5).map(s => ({ hour: String(s.t).padStart(2, "0"), temp: s.temp, code: s.code }));
                    root.desc = root.label(root.code);
                    root.ready = true;
                } catch (e) {
                    console.warn("weather:", e);
                }
            }
        }
    }
}
