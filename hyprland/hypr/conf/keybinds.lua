-- Phím tắt kiểu Linux / Windows quen tay (giao diện vẫn kiểu macOS).
-- Ctrl+C/V/X/Z/A/S… để nguyên cho từng app; SUPER = phím Windows.

local SUPER    = "SUPER"
local SCRIPTS  = DOTFILES .. "/scripts"
local terminal = "ptyxis --new-window"   -- Terminal của GNOME (Ptyxis)

local function super(keys) return SUPER .. " + " .. keys end

-- Báo cho Quickshell qua sự kiện Hyprland ("custom>>cupertino:…" trên socket2):
-- không phải chạy thêm process, nên HUD / bộ chuyển app phản hồi tức thì.
local function notify_shell(ev) hl.dispatch(hl.dsp.event("cupertino:" .. ev)) end
local function active(fn) return function() local w = hl.get_active_window(); if w then fn(w) end end end

-- ── Ứng dụng ────────────────────────────────────────────────────────────────
hl.bind(super("space"),    hl.dsp.exec_cmd(SCRIPTS .. "/spotlight.sh"),                   { desc = "Tìm kiếm (Spotlight)" })
hl.bind(super("A"),        hl.dsp.exec_cmd("quickshell ipc call launchpad toggle"),       { desc = "Launchpad" })
hl.bind("CTRL + ALT + T",  hl.dsp.exec_cmd(terminal),                                     { desc = "Terminal" })
hl.bind(super("E"),        hl.dsp.exec_cmd("nautilus --new-window"),                       { desc = "Trình quản lý tệp" })
hl.bind(super("V"),        hl.dsp.exec_cmd(SCRIPTS .. "/clipboard-history.sh"),           { desc = "Lịch sử clipboard" })
hl.bind(super("period"),   hl.dsp.exec_cmd(SCRIPTS .. "/emoji-picker.sh"),                { desc = "Emoji" })
hl.bind(super("I"),        hl.dsp.exec_cmd("quickshell ipc call settings open \"\""),   { desc = "Cài đặt hệ thống" })

-- ── Cửa sổ ──────────────────────────────────────────────────────────────────
hl.bind("ALT + F4",        function() cupertino_close(hl.get_active_window()) end,                                         { desc = "Đóng cửa sổ" })
hl.bind("CTRL + ALT + Escape", hl.dsp.window.kill(),                                      { desc = "Buộc thoát" })
hl.bind(super("up"),       active(function(w) cupertino_zoom(w) end),                     { desc = "Phóng to / trả cỡ cũ" })
hl.bind(super("down"),     active(function(w) cupertino_minimize(w) end),                 { desc = "Thu nhỏ xuống Dock" })
hl.bind(super("left"),     active(function(w) cupertino_tile(w, "left") end),             { desc = "Xếp sang nửa trái màn hình" })
hl.bind(super("right"),    active(function(w) cupertino_tile(w, "right") end),            { desc = "Xếp sang nửa phải màn hình" })
hl.bind(super("H"),        active(function(w) cupertino_minimize(w) end),                 { desc = "Ẩn xuống Dock" })
hl.bind(super("M"),        active(function(w) cupertino_minimize(w) end),                 { desc = "Thu nhỏ xuống Dock" })
hl.bind(super("F"),        active(function(w) cupertino_fullscreen(w) end),               { desc = "Toàn màn hình" })
hl.bind(super("SHIFT + F"), hl.dsp.window.float({ action = "toggle" }),                    { desc = "Thả nổi / xếp lát" })
hl.bind(super("mouse:272"), hl.dsp.window.drag(),   { mouse = true })                     -- Super + kéo: di chuyển
hl.bind(super("mouse:273"), hl.dsp.window.resize(), { mouse = true })                     -- Super + chuột phải: đổi cỡ

-- Alt+Tab: bộ chuyển ứng dụng (Quickshell, components/AppSwitcher.qml).
-- Giữ Alt, bấm Tab / Shift+Tab để chọn, nhả Alt để chuyển, Alt+Esc huỷ.
-- Sự kiện nhả Alt có lúc không tới (bàn phím đi qua bộ gõ fcitx5) → khi bảng đang mở, cứ 40 ms hỏi
-- Alt còn giữ không; chỉ tin cách này khi đã thấy Alt "đang giữ" ít nhất một lần.
local switching = false
local ALT_KEYS = { "Alt_L", "Alt_R", 64, 108, 56, 100 }
local function alt_down()
    for _, k in ipairs(ALT_KEYS) do
        local ok, down = pcall(hl.is_key_down, k)
        if ok and down then return true end
    end
    return false
end
local seen_down, polling = false, false
local function poll_release()
    if not switching then polling = false; return end
    if alt_down() then seen_down = true
    elseif seen_down then
        switching = false; polling = false
        notify_shell("switcher:commit")
        return
    end
    hl.timer(poll_release, { timeout = 40, type = "oneshot" })
end
local function switcher(ev)
    return function()
        if not switching then seen_down = false end
        switching = true
        notify_shell("switcher:" .. ev)
        if not polling then polling = true; poll_release() end
    end
end
hl.bind("ALT + Tab",         switcher("next"), { desc = "Chuyển ứng dụng" })
hl.bind("ALT + SHIFT + Tab", switcher("prev"), { desc = "Chuyển ứng dụng (lùi)" })
local function alt_released()
    if switching then switching = false; notify_shell("switcher:commit") end
end
hl.bind("ALT + Alt_L", alt_released, { release = true })
hl.bind("ALT + Alt_R", alt_released, { release = true })
hl.bind("ALT + Escape", function()
    if switching then switching = false; notify_shell("switcher:cancel") end
end)

-- ── Màn hình ảo (Spaces) ────────────────────────────────────────────────────
-- Ctrl+←/→ để cho app (nhảy từng từ); đổi Space bằng Ctrl+Alt+←/→ hoặc Super+số.
-- cupertino_space (conf/windowfx.lua): xoay khối lập phương nếu bật hiệu ứng, không thì trượt như cũ
hl.bind("CTRL + ALT + left",  function() cupertino_space("r-1") end, { desc = "Space trái" })
hl.bind("CTRL + ALT + right", function() cupertino_space("r+1") end, { desc = "Space phải" })
hl.bind(super("Tab"),         hl.dsp.exec_cmd(SCRIPTS .. "/mission-control.sh"), { desc = "Mission Control" })
hl.bind("CTRL + ALT + up",    hl.dsp.exec_cmd(SCRIPTS .. "/mission-control.sh"), { desc = "Mission Control" })
-- Nhấn rồi nhả riêng phím Super (không kèm phím nào) → Mission Control, như phím Windows / GNOME.
-- Bind "khi nhả": Hyprland bỏ qua nếu giữa lúc nhấn và nhả có phím khác (Super+E, Super+1… vẫn như cũ).
hl.bind("SUPER + Super_L", hl.dsp.exec_cmd(SCRIPTS .. "/mission-control.sh"), { release = true, desc = "Mission Control (nhấn Super)" })
hl.bind("CTRL + ALT + down",  hl.dsp.workspace.toggle_special("minimized"),       { desc = "Cửa sổ đã ẩn" })
for i = 1, 9 do
    hl.bind(super(i),               function() cupertino_space(i) end)
    hl.bind(super("SHIFT + " .. i), hl.dsp.window.move({ workspace = i }))
end

-- ── Chụp màn hình ───────────────────────────────────────────────────────────
hl.bind("Print",              hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh full"),     { desc = "Chụp toàn màn hình" })
hl.bind("SHIFT + Print",      hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh region"),   { desc = "Chụp vùng" })
hl.bind(super("SHIFT + S"),   hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh region"),   { desc = "Chụp vùng" })
hl.bind("CTRL + SHIFT + Print", hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh annotate"), { desc = "Chụp vùng + chú thích" })
-- Quay video màn hình (Super Shift 5 của macOS đã dùng cho "chuyển cửa sổ sang Space 5"):
-- bấm vào màn hình = quay cả màn hình, kéo = một vùng; bấm lại hoặc nút ■ trên Menu Bar = dừng.
hl.bind(super("ALT + R"),     hl.dsp.exec_cmd(SCRIPTS .. "/screen-record.sh toggle"),      { desc = "Quay màn hình (bật/tắt)" })

-- ── Phiên làm việc ──────────────────────────────────────────────────────────
hl.bind(super("L"), hl.dsp.exec_cmd("pidof hyprlock || hyprlock"), { desc = "Khóa màn hình" })
hl.bind("CTRL + ALT + Delete",
    hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
    { desc = "Đăng xuất" })
hl.bind(super("SHIFT + R"), hl.dsp.reload_config(), { desc = "Reload Hyprland" })

-- ── Phím chức năng phần cứng (âm lượng, độ sáng, media) ─────────────────
local hw = { locked = true, repeating = true }
-- Kèm HUD kiểu macOS (components/OSD.qml)
local function with_osd(command, kind)
    return function() hl.dispatch(hl.dsp.exec_cmd(command)); notify_shell("osd:" .. kind) end
end
hl.bind("XF86AudioRaiseVolume",  with_osd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", "volume"), hw)
hl.bind("XF86AudioLowerVolume",  with_osd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "volume"),      hw)
hl.bind("XF86AudioMute",         with_osd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "volume"),     { locked = true })
hl.bind("XF86AudioMicMute",      with_osd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "mic"),      { locked = true })
hl.bind("XF86MonBrightnessUp",   with_osd("brightnessctl -e4 -n2 set 5%+", "brightness"),              hw)
hl.bind("XF86MonBrightnessDown", with_osd("brightnessctl -e4 -n2 set 5%-", "brightness"),              hw)
hl.bind("XF86KbdBrightnessUp",   with_osd("brightnessctl -d '*::kbd_backlight' set +1", "kbd"),        hw)
hl.bind("XF86KbdBrightnessDown", with_osd("brightnessctl -d '*::kbd_backlight' set 1-", "kbd"),        hw)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
