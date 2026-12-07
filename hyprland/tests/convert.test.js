// Kiểm thử đổi đơn vị / tiền tệ của Spotlight:  gjs hyprland/tests/convert.test.js
const GLib = imports.gi.GLib;
const here = GLib.path_get_dirname(imports.system.programPath || "hyprland/tests/x");
const [, bytes] = GLib.file_get_contents(here + "/../quickshell/components/convert.js");
const src = new TextDecoder().decode(bytes).replace(".pragma library", "");
const C = new Function(src + "; return { convert, parseNum };")();
let n = 0;
function eq(a, b, m) { n++; if (a !== b) throw new Error("FAIL " + m + " — got " + JSON.stringify(a) + ", want " + JSON.stringify(b)); }
function near(a, b, m) { n++; if (Math.abs(a - b) > Math.abs(b) * 1e-6 + 1e-9) throw new Error("FAIL " + m + " — got " + a + ", want " + b); }
const R = { USD: 1, VND: 25000, EUR: 0.9, JPY: 150 };

near(C.convert("5 km to mi").value, 3.10685596, "km→mi");
near(C.convert("5km mi").value, 3.10685596, "km mi không có 'to'");
near(C.convert("100 f in c").value, 37.7777778, "°F→°C");
near(C.convert("37 °C").value, 98.6, "°C mặc định → °F");
near(C.convert("70 kg lb").value, 154.323584, "kg→lb");
near(C.convert("2 GB MB").value, 2000, "GB→MB");
near(C.convert("1 gib gb").value, 1.073741824, "GiB→GB");
near(C.convert("1,5 km m").value, 1500, "dấu phẩy thập phân");
near(C.convert("100 km/h mph").value, 62.1371192, "tốc độ");
near(C.convert("2 giờ phút").value, 120, "tiếng Việt có dấu");
near(C.convert("1 lạng g").value, 37.5, "lạng");
eq(C.convert("5 km kg"), null, "khác nhóm → null");
eq(C.convert("hello"), null, "chữ thường → null");
eq(C.convert("12*8"), null, "phép tính không phải đơn vị");
eq(C.convert("firefox"), null, "tên app");

near(C.convert("100 usd", R).value, 2500000, "USD mặc định → VND");
near(C.convert("$100", R).value, 2500000, "ký hiệu $ đứng trước");
near(C.convert("50 euro sang usd", R).value, 55.5555556, "EUR→USD");
near(C.convert("1tr vnd usd", R).value, 40, "1 triệu VND → USD");
near(C.convert("500k đ", R).value, 20, "500k đồng → USD");
eq(C.convert("100 usd jpy", R).text, "100 USD = 15,000 JPY", "chuỗi hiển thị");
eq(C.convert("100 usd", null).pending, true, "chưa có tỷ giá → pending");

near(C.parseNum("1,000"), 1000, "nghìn có phẩy");
near(C.parseNum("2.5k"), 2500, "k");
print("convert: " + n + " kiểm thử OK");
