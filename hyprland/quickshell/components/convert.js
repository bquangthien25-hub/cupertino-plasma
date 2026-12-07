// Đổi đơn vị & tiền tệ cho Spotlight (thuần JS, kiểm thử: gjs hyprland/tests/convert.test.js).
//   "5 km to mi" · "100 f in c" · "70kg lb" · "2 GB MB" · "100 usd" (→ VND) · "50 euro sang usd"
// convert(text, rates) → { value, from, to, text } | null. rates: { USD: 1, VND: 26000, … } (gốc USD).
.pragma library

// Mỗi đơn vị: [nhóm, hệ số so với đơn vị gốc của nhóm]. Nhiệt độ xử lý riêng.
const UNITS = {
    // độ dài (m)
    mm: ["len", 0.001], cm: ["len", 0.01], m: ["len", 1], km: ["len", 1000],
    in: ["len", 0.0254], inch: ["len", 0.0254], inches: ["len", 0.0254], '"': ["len", 0.0254],
    ft: ["len", 0.3048], feet: ["len", 0.3048], foot: ["len", 0.3048],
    yd: ["len", 0.9144], yard: ["len", 0.9144], mi: ["len", 1609.344], mile: ["len", 1609.344], miles: ["len", 1609.344],
    nmi: ["len", 1852],
    // khối lượng (kg)
    mg: ["mass", 1e-6], g: ["mass", 0.001], kg: ["mass", 1], t: ["mass", 1000], tan: ["mass", 1000], ton: ["mass", 1000],
    lb: ["mass", 0.45359237], lbs: ["mass", 0.45359237], pound: ["mass", 0.45359237], oz: ["mass", 0.028349523125],
    lang: ["mass", 0.0375], chi: ["mass", 0.00375], yen: ["mass", 10], ta: ["mass", 100],
    // thể tích (l)
    ml: ["vol", 0.001], l: ["vol", 1], lit: ["vol", 1], liter: ["vol", 1], litre: ["vol", 1],
    gal: ["vol", 3.785411784], gallon: ["vol", 3.785411784], floz: ["vol", 0.0295735295625],
    cup: ["vol", 0.2365882365], m3: ["vol", 1000],
    // diện tích (m²)
    m2: ["area", 1], km2: ["area", 1e6], ha: ["area", 1e4], acre: ["area", 4046.8564224], ft2: ["area", 0.09290304],
    sao: ["area", 360], mau: ["area", 3600],
    // tốc độ (m/s)
    "m/s": ["speed", 1], "km/h": ["speed", 1 / 3.6], kmh: ["speed", 1 / 3.6], kph: ["speed", 1 / 3.6],
    mph: ["speed", 0.44704], kn: ["speed", 0.514444], knot: ["speed", 0.514444],
    // dữ liệu (byte)
    b: ["data", 1], byte: ["data", 1], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12],
    kib: ["data", 1024], mib: ["data", 1048576], gib: ["data", 1073741824], tib: ["data", 1099511627776],
    // thời gian (s)
    ms: ["time", 0.001], s: ["time", 1], sec: ["time", 1], giay: ["time", 1], min: ["time", 60], phut: ["time", 60],
    h: ["time", 3600], hr: ["time", 3600], hour: ["time", 3600], gio: ["time", 3600],
    day: ["time", 86400], ngay: ["time", 86400], week: ["time", 604800], tuan: ["time", 604800],
    year: ["time", 31557600], nam: ["time", 31557600],
    // nhiệt độ
    c: ["temp", 0], "°c": ["temp", 0], celsius: ["temp", 0], f: ["temp", 0], "°f": ["temp", 0],
    fahrenheit: ["temp", 0], k: ["temp", 0], kelvin: ["temp", 0]
};
// Tên hiển thị
const LABEL = { "°c": "°C", c: "°C", celsius: "°C", "°f": "°F", f: "°F", fahrenheit: "°F", k: "K", kelvin: "K",
                m2: "m²", km2: "km²", ft2: "ft²", m3: "m³", kb: "KB", mb: "MB", gb: "GB", tb: "TB",
                kib: "KiB", mib: "MiB", gib: "GiB", tib: "TiB", b: "B", l: "L", ml: "mL" };
// Đơn vị đích mặc định khi chỉ gõ "5 km"
const DEFAULT_TO = { km: "mi", mi: "km", mile: "km", miles: "km", m: "ft", ft: "m", feet: "m", cm: "in", in: "cm", inch: "cm",
                     kg: "lb", lb: "kg", lbs: "kg", pound: "kg", g: "oz", oz: "g", l: "gal", gal: "l", c: "f", "°c": "°f",
                     f: "c", "°f": "°c", celsius: "f", fahrenheit: "c", "km/h": "mph", kmh: "mph", mph: "km/h",
                     gb: "gib", gib: "gb", mb: "mib", tb: "tib", ha: "m2", acre: "ha" };

// Tiền tệ: mã ISO và tên gọi thường gặp
const CUR_ALIAS = { "$": "USD", usd: "USD", "đô": "USD", do: "USD", dollar: "USD", dollars: "USD",
                    "€": "EUR", eur: "EUR", euro: "EUR", euros: "EUR", "£": "GBP", gbp: "GBP", "¥": "JPY", jpy: "JPY", yen_jp: "JPY",
                    vnd: "VND", "đ": "VND", "₫": "VND", dong: "VND", "đồng": "VND", vnđ: "VND",
                    cny: "CNY", rmb: "CNY", "tệ": "CNY", te: "CNY", krw: "KRW", won: "KRW", thb: "THB", baht: "THB",
                    sgd: "SGD", aud: "AUD", cad: "CAD", chf: "CHF", hkd: "HKD", twd: "TWD", inr: "INR", rub: "RUB",
                    myr: "MYR", idr: "IDR", php: "PHP", lak: "LAK", khr: "KHR" };

function norm(u) {
    return (u || "").toLowerCase().trim()
        .replace(/²/g, "2").replace(/³/g, "3").replace(/^º/, "°");
}
function stripVi(s) { return s.normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d") }

function unitKey(u) {
    const n = norm(u);
    if (UNITS[n]) return n;
    const s = stripVi(n);
    if (UNITS[s]) return s;
    if (n.endsWith("s") && UNITS[n.slice(0, -1)]) return n.slice(0, -1);
    return "";
}
function curKey(u, rates) {
    const n = norm(u);
    if (CUR_ALIAS[n]) return CUR_ALIAS[n];
    const up = n.toUpperCase();
    if (/^[A-Z]{3}$/.test(up) && rates && rates[up]) return up;
    return "";
}

function toKelvin(v, u) {
    if (u === "f" || u === "°f" || u === "fahrenheit") return (v - 32) * 5 / 9 + 273.15;
    if (u === "k" || u === "kelvin") return v;
    return v + 273.15;
}
function fromKelvin(v, u) {
    if (u === "f" || u === "°f" || u === "fahrenheit") return (v - 273.15) * 9 / 5 + 32;
    if (u === "k" || u === "kelvin") return v;
    return v - 273.15;
}

// Số hiển thị: tối đa 6 chữ số có nghĩa, ngăn cách hàng nghìn
function fmt(v, cur) {
    if (!isFinite(v)) return "";
    const abs = Math.abs(v);
    let digits = cur ? (abs >= 100 ? 0 : 2) : abs >= 1000 ? 1 : abs >= 1 ? 4 : 6;
    let r = Number(v.toFixed(digits));
    if (!cur && abs > 0 && abs < 1e-4) return v.toExponential(3);
    const parts = String(r).split(".");
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return parts.join(".");
}
function label(u) { return LABEL[u] || u }

// "1,5" → 1.5 ; "1,000" → 1000 ; "2.5k" → 2500
function parseNum(s) {
    let t = s.replace(/\s/g, "");
    let mult = 1;
    const m = t.match(/^(.*?)(k|tr|m|ty|tỷ|triệu|nghìn|ngàn)$/i);
    if (m && m[1] !== "") {
        const w = m[2].toLowerCase();
        mult = w === "k" || w === "nghìn" || w === "ngàn" ? 1e3 : w === "tr" || w === "m" || w === "triệu" ? 1e6 : 1e9;
        t = m[1];
    }
    if (/^\d{1,3}(,\d{3})+(\.\d+)?$/.test(t)) t = t.replace(/,/g, "");
    else if (/^\d+,\d+$/.test(t)) t = t.replace(",", ".");
    if (!/^\d*\.?\d+$/.test(t)) return NaN;
    return parseFloat(t) * mult;
}

const MULT = "(?:\\s*(?:k|tr|triệu|nghìn|ngàn|tỷ|ty)(?=\\s|$))?";   // "500k đ", không nuốt "k" của "5km"
const TO = "(?:\\s+(?:(?:to|in|sang|ra|=|->|→)\\s+)?([^\\s\\d]+))?";
const RE = new RegExp("^\\s*([0-9][0-9.,]*" + MULT + ")\\s*([^\\s\\d]+)" + TO + "\\s*$", "i");
const RE_PREFIX = new RegExp("^\\s*([$€£¥₫])\\s*([0-9][0-9.,]*" + MULT + ")" + TO + "\\s*$", "i");

function convert(text, rates) {
    let m = (text || "").match(RE_PREFIX), num, from, to;
    if (m) { num = m[2]; from = m[1]; to = m[3]; }
    else {
        m = (text || "").match(RE);
        if (!m) return null;
        num = m[1]; from = m[2]; to = m[3];
    }
    const v = parseNum(num);
    if (isNaN(v)) return null;

    // Tiền tệ
    const cf = curKey(from, rates);
    if (cf) {
        let ct = to ? curKey(to, rates) : (cf === "VND" ? "USD" : "VND");
        if (!ct || !rates || !rates[cf] || !rates[ct]) return ct && cf ? { pending: true, from: cf, to: ct } : null;
        const out = v / rates[cf] * rates[ct];
        return { value: out, from: cf, to: ct, currency: true,
                 text: fmt(v, true) + " " + cf + " = " + fmt(out, true) + " " + ct, result: fmt(out, true) + " " + ct };
    }

    // Đơn vị
    const uf = unitKey(from);
    if (!uf) return null;
    const ut = to ? unitKey(to) : (DEFAULT_TO[uf] || "");
    if (!ut) return null;
    const gf = UNITS[uf][0], gt = UNITS[ut][0];
    if (gf !== gt || uf === ut) return null;
    const out = gf === "temp" ? fromKelvin(toKelvin(v, uf), ut) : v * UNITS[uf][1] / UNITS[ut][1];
    return { value: out, from: uf, to: ut,
             text: fmt(v) + " " + label(uf) + " = " + fmt(out) + " " + label(ut), result: fmt(out) + " " + label(ut) };
}
