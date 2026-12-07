.pragma library
// Lật trang Launchpad bằng touchpad / con lăn — logic thuần (không phụ thuộc QML) để kiểm thử
// được (tests/paging.test.js).
//
// Trạng thái: { page, drag, dragging, lastStep, vel, lastT }
//   page      trang đang ở
//   drag      độ lệch (px) đang kéo theo ngón tay, dương = kéo sang phải (về trang trước)
//   dragging  đang vuốt touchpad
//   lastStep  thời điểm (ms) lần lật trang gần nhất bằng con lăn chuột
//   vel       vận tốc gần nhất (px/ms) để vuốt nhanh cũng lật được dù quãng ngắn
//
// Touchpad (có pixelDelta hoặc phase): trang chạy theo ngón tay từng sự kiện (nhân DRAG_GAIN); nhấc tay (ScrollEnd hoặc
// hết sự kiện ~140 ms) thì lật nếu đã kéo quá ngưỡng hoặc vuốt nhanh, không thì trượt về chỗ cũ.
// Sự kiện kết thúc mang độ lệch 0 KHÔNG BAO GIỜ làm đổi trang (lỗi cũ: bật ngược về trang đầu).
// Con lăn chuột (angleDelta bội số 120, không pixelDelta): mỗi nấc một trang, nghỉ 250 ms.

var PHASE_NONE = 0, PHASE_BEGIN = 1, PHASE_UPDATE = 2, PHASE_END = 3, PHASE_MOMENTUM = 4;
var WHEEL_COOLDOWN = 250;   // ms giữa hai lần lật bằng con lăn
var FLICK_SPEED = 0.45;     // px/ms (sau DRAG_GAIN): gẩy nhanh hơn mức này là lật dù quãng ngắn
var DRAG_GAIN = 1.8;        // trang chạy xa hơn ngón tay: touchpad nhỏ hơn màn hình nhiều (như macOS)
var SNAP_RATIO = 0.2;       // kéo quá 20% bề rộng trang (tối đa SNAP_MAX px) là lật
var SNAP_MAX = 160;
var EDGE_RESIST = 0.3;      // trang đầu/cuối: kéo quá mép chỉ đi 30% (dây thun)

function initial(page) {
    return { page: page || 0, drag: 0, dragging: false, lastStep: -1e9, vel: 0, lastT: 0 };
}

function clampPage(p, pages) { return Math.max(0, Math.min(pages - 1, p)); }

// Độ lệch hiển thị: trang đầu kéo sang phải / trang cuối kéo sang trái thì có lực cản
function shown(st, pages) {
    var atStart = st.page <= 0 && st.drag > 0;
    var atEnd = st.page >= pages - 1 && st.drag < 0;
    return (atStart || atEnd) ? st.drag * EDGE_RESIST : st.drag;
}

// Bắt đầu vuốt khi trang còn đang trượt (animation chốt trang chưa xong): nhận vị trí đang
// hiển thị làm điểm xuất phát thay vì giật về trang đích. visualDrag = độ lệch thật so với trang.
function grab(st, visualDrag) {
    var s = copy(st);
    s.drag = visualDrag;
    return s;
}

function copy(st) {
    return { page: st.page, drag: st.drag, dragging: st.dragging, lastStep: st.lastStep, vel: st.vel, lastT: st.lastT };
}

// Kết thúc thao tác vuốt: chọn trang đích rồi trả độ lệch về 0
function release(st, width, pages) {
    var s = copy(st);
    if (!s.dragging) return s;
    var threshold = Math.min(width * SNAP_RATIO, SNAP_MAX);
    var target = s.page;
    if (s.drag <= -threshold || s.vel <= -FLICK_SPEED) target = s.page + 1;
    else if (s.drag >= threshold || s.vel >= FLICK_SPEED) target = s.page - 1;
    s.page = clampPage(target, pages);
    s.drag = 0; s.dragging = false; s.vel = 0;
    return s;
}

// ev: { px, py, ax, ay, phase } (pixelDelta, angleDelta, phase của WheelEvent); now: ms
// Trả về { state, needsIdleTimer } — needsIdleTimer: khởi động lại hẹn giờ "hết sự kiện"
function wheel(st, ev, width, pages, now) {
    var s = copy(st);
    var touch = (ev.px !== 0 || ev.py !== 0) || (ev.phase !== PHASE_NONE && ev.phase !== undefined);
    if (touch) {
        if (ev.phase === PHASE_END) return { state: release(s, width, pages), needsIdleTimer: false };
        if (ev.phase === PHASE_MOMENTUM) return { state: s, needsIdleTimer: false };  // bỏ quán tính
        var d = (Math.abs(ev.px) >= Math.abs(ev.py) ? ev.px : ev.py) * DRAG_GAIN;
        if (d === 0) return { state: s, needsIdleTimer: s.dragging };
        var dt = Math.max(1, now - (s.lastT || now - 16));
        s.vel = s.dragging ? 0.6 * s.vel + 0.4 * (d / dt) : d / 16;
        s.lastT = now;
        s.dragging = true;
        // không kéo quá một trang mỗi lần vuốt
        s.drag = Math.max(-width, Math.min(width, s.drag + d));
        return { state: s, needsIdleTimer: true };
    }
    // con lăn chuột
    var a = Math.abs(ev.ax) >= Math.abs(ev.ay) ? ev.ax : ev.ay;
    if (a === 0) return { state: s, needsIdleTimer: false };
    if (now - s.lastStep < WHEEL_COOLDOWN) return { state: s, needsIdleTimer: false };
    s.lastStep = now;
    s.page = clampPage(s.page + (a < 0 ? 1 : -1), pages);
    return { state: s, needsIdleTimer: false };
}
