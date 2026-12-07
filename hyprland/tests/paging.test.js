// Kiểm thử logic lật trang Launchpad (chạy bằng gjs, có sẵn trên Fedora):
//   gjs hyprland/tests/paging.test.js
const GLib = imports.gi.GLib;
const here = GLib.path_get_dirname(imports.system.programPath || "hyprland/tests/x");
const [, bytes] = GLib.file_get_contents(here + "/../quickshell/components/paging.js");
const src = new TextDecoder().decode(bytes).replace(".pragma library", "");
function assert(c, m) { if (!c) throw new Error("FAIL: " + (m || "")); }
assert.strictEqual = (a, b, m) => { if (a !== b) throw new Error("FAIL: " + (m || "") + " — got " + a + ", want " + b); };
const P = new Function(src + "; return { initial, wheel, release, shown, grab };")();
const W = 1000, PAGES = 3;
let t = 0;
// Một lần vuốt touchpad: n sự kiện, mỗi sự kiện d px, rồi sự kiện kết thúc độ lệch 0
function swipe(st, d, n, opts = {}) {
  st = P.wheel(st, { px: 0, py: 0, ax: 0, ay: 0, phase: 1 }, W, PAGES, t).state;
  for (let i = 0; i < n; i++) { t += opts.dt || 16; st = P.wheel(st, { px: d, py: 0, ax: d * 2, ay: 0, phase: 2 }, W, PAGES, t).state; }
  t += 16;
  if (opts.noEnd) return st;   // compositor không gửi ScrollEnd → hẹn giờ gọi release
  return P.wheel(st, { px: 0, py: 0, ax: 0, ay: 0, phase: 3 }, W, PAGES, t).state;
}
let s = P.initial(0);
// 1) vuốt sang trái (ngón tay qua trái, delta âm) quá ngưỡng → trang 2, và GIỮ ở đó
s = swipe(s, -20, 15);              assert.strictEqual(s.page, 1, "vuốt trái → trang 2"); assert.strictEqual(s.drag, 0);
// 2) sự kiện kết thúc lẻ (độ lệch 0) không được làm lùi trang
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: 0, phase: 3 }, W, PAGES, t += 50).state; assert.strictEqual(s.page, 1, "end lẻ không lùi");
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: 0, phase: 0 }, W, PAGES, t += 50).state; assert.strictEqual(s.page, 1, "sự kiện rỗng không lùi");
// 3) một lần vuốt dài chỉ lật MỘT trang (không lao tới cuối)
s = P.initial(0); s = swipe(s, -40, 60); assert.strictEqual(s.page, 1, "vuốt dài chỉ 1 trang");
// 4) vuốt ngắn và chậm → trượt về chỗ cũ
s = P.initial(1); s = swipe(s, -5, 5, { dt: 40 }); assert.strictEqual(s.page, 1, "vuốt ngắn chậm giữ trang");
// 5) vuốt ngắn nhưng nhanh → vẫn lật
s = P.initial(1); s = swipe(s, -25, 3, { dt: 8 }); assert.strictEqual(s.page, 2, "vuốt nhanh lật");
// 6) vuốt phải về trang trước
s = P.initial(2); s = swipe(s, 25, 10); assert.strictEqual(s.page, 1, "vuốt phải lùi trang");
// 7) mép: trang đầu kéo phải → không âm, có lực cản
s = P.initial(0); s = swipe(s, 30, 10, { noEnd: true }); assert(Math.abs(P.shown(s, PAGES)) < Math.abs(s.drag), "lực cản ở mép");
s = P.release(s, W, PAGES); assert.strictEqual(s.page, 0, "mép đầu giữ trang 0");
// 8) không có ScrollEnd: release do hẹn giờ
s = P.initial(0); s = swipe(s, -20, 15, { noEnd: true }); assert(s.dragging); s = P.release(s, W, PAGES); assert.strictEqual(s.page, 1);
// 9) quán tính (momentum) bị bỏ qua
s = P.initial(1); s = P.wheel(s, { px: -80, py: 0, ax: 0, ay: 0, phase: 4 }, W, PAGES, t += 10).state; assert.strictEqual(s.page, 1); assert.strictEqual(s.drag, 0);
// 10) con lăn chuột: mỗi nấc một trang, có nghỉ
s = P.initial(0);
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: -120, phase: 0 }, W, PAGES, 10000).state; assert.strictEqual(s.page, 1);
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: -120, phase: 0 }, W, PAGES, 10050).state; assert.strictEqual(s.page, 1, "trong thời gian nghỉ");
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: -120, phase: 0 }, W, PAGES, 10400).state; assert.strictEqual(s.page, 2);
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: -120, phase: 0 }, W, PAGES, 10800).state; assert.strictEqual(s.page, 2, "không quá trang cuối");
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: 120, phase: 0 }, W, PAGES, 11200).state; assert.strictEqual(s.page, 1, "lăn lên lùi trang");
// 11) vuốt dọc 2 ngón (touchpad) cũng lật trang như macOS
s = P.initial(0); s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: 0, phase: 1 }, W, PAGES, t += 10).state;
for (let i = 0; i < 12; i++) s = P.wheel(s, { px: 0, py: -20, ax: 0, ay: -40, phase: 2 }, W, PAGES, t += 16).state;
s = P.wheel(s, { px: 0, py: 0, ax: 0, ay: 0, phase: 3 }, W, PAGES, t += 16).state; assert.strictEqual(s.page, 1, "vuốt dọc");
// 12) gẩy nhẹ: ngón tay chỉ đi ~12% bề rộng trang (chậm) vẫn lật nhờ DRAG_GAIN + ngưỡng 20%
s = P.initial(0); s = swipe(s, -12, 10, { dt: 30 }); assert.strictEqual(s.page, 1, "gẩy nhẹ lật trang");
// 13) vuốt khi trang còn đang trượt: tiếp tục từ vị trí đang hiển thị
s = P.grab(P.initial(1), 300); s = swipe(s, -5, 2, { dt: 40, noEnd: true }); assert(s.drag > 250 && s.drag < 300, "giữ vị trí đang trượt");
print("paging: 13 nhóm kiểm thử OK");
