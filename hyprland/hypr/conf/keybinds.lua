-- Phím tắt chuẩn macOS. CMD = SUPER (= phím Alt vật lý sát Space nhờ
-- kb_options altwin:swap_lalt_lwin). OPT = ALT (= phím Win vật lý).

local CMD      = "SUPER"
local SCRIPTS  = DOTFILES .. "/scripts"
local terminal = "kitty"

local function cmd(keys) return CMD .. " + " .. keys end

-- Báo cho Quickshell qua sự kiện Hyprland ("custom>>cupertino:…" trên socket2):
-- không phải chạy thêm process, nên HUD / bộ chuyển app phản hồi tức thì.
local function notify_shell(ev) hl.dispatch(hl.dsp.event("cupertino:" .. ev)) end

-- ── Ứng dụng ────────────────────────────────────────────────────────────────
hl.bind(cmd("space"),  hl.dsp.exec_cmd(SCRIPTS .. "/spotlight.sh"),  { desc = "Spotlight" })
-- phím Ctrl + Alt + T trên bàn phím (Alt trái đã đổi thành SUPER = Cmd)
hl.bind("CTRL + SUPER + T", hl.dsp.exec_cmd(terminal),               { desc = "Terminal" })
hl.bind(cmd("SHIFT + V"), hl.dsp.exec_cmd(SCRIPTS .. "/clipboard-history.sh"), { desc = "Lịch sử clipboard" })

-- ── Cửa sổ ──────────────────────────────────────────────────────────────────
-- Cmd+Q: đóng hẳn ứng dụng (gửi yêu cầu đóng lịch sự, như killactive).
-- Đang mở bộ chuyển ⌘Tab: thoát ứng dụng đang được chọn trong dải (như macOS).
local switching = false
hl.bind(cmd("Q"), function()
    if switching then notify_shell("switcher:quit") else cupertino_menu("quit") end
end, { desc = "Thoát ứng dụng" })
-- Cmd+Option+Esc: Force Quit (SIGKILL)
hl.bind(cmd("ALT + Escape"), hl.dsp.window.kill(), { desc = "Force Quit" })
-- Cmd+W (đóng tab) nằm trong conf/mackeys.lua vì phụ thuộc loại ứng dụng.

-- Như macOS: Cmd+H ẩn ứng dụng (mọi cửa sổ của app) · Cmd+Option+H ẩn app khác · Cmd+M thu
-- nhỏ cửa sổ xuống Dock · Cmd+F là Tìm (conf/mackeys.lua). Phóng to: nút xanh, nhấp đúp thanh
-- tiêu đề, hoặc menu Cửa sổ › Thu phóng. (Hàm cupertino_menu ở conf/mackeys.lua.)
hl.bind(cmd("H"), function() cupertino_menu("hide") end, { desc = "Ẩn ứng dụng" })
hl.bind(cmd("ALT + H"), function() cupertino_menu("hide_others") end, { desc = "Ẩn ứng dụng khác" })
hl.bind(cmd("M"), function() cupertino_menu("minimize") end, { desc = "Thu nhỏ" })
-- Cmd+Ctrl+F: toàn màn hình thật như macOS
hl.bind(cmd("CTRL + F"), hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { desc = "Toàn màn hình" })
-- Cmd+Shift+F: thả nổi / xếp lát
hl.bind(cmd("SHIFT + F"), hl.dsp.window.float({ action = "toggle" }), { desc = "Thả nổi" })

-- Cmd+Tab: bộ chuyển ứng dụng kiểu macOS (Quickshell, components/AppSwitcher.qml).
-- Giữ ⌘ + Tab / ⇧Tab để chọn, nhả ⌘ để chuyển, ⌘Esc huỷ, ⌘Q thoát app đang chọn.
-- Sự kiện nhả phím ⌘ có lúc không tới (bàn phím đi qua bộ gõ fcitx5) → bảng chuyển app treo.
-- Nên khi bảng đang mở, cứ 40 ms hỏi ⌘ còn giữ không; chỉ tin cách này sau khi đã thấy ⌘ "đang giữ"
-- ít nhất một lần (tránh chuyển ngay nếu máy không báo được trạng thái phím).
local CMD_KEYS = { "Super_L", "Super_R", 133, 134, 125, 126 }
local function cmd_down()
    for _, k in ipairs(CMD_KEYS) do
        local ok, down = pcall(hl.is_key_down, k)
        if ok and down then return true end
    end
    return false
end
local seen_down, polling = false, false
local function poll_release()
    if not switching then polling = false; return end
    if cmd_down() then seen_down = true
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
hl.bind(cmd("Tab"),         switcher("next"), { desc = "Chuyển ứng dụng" })
hl.bind(cmd("SHIFT + Tab"), switcher("prev"), { desc = "Chuyển ứng dụng (lùi)" })
local function cmd_released()
    if switching then switching = false; notify_shell("switcher:commit") end
end
hl.bind("SUPER + Super_L", cmd_released, { release = true })
hl.bind("SUPER + Super_R", cmd_released, { release = true })
hl.bind(cmd("Escape"), function()
    if switching then switching = false; notify_shell("switcher:cancel") end
end)

-- Option+Tab: xoay vòng từng cửa sổ và đưa lên trên cùng
local function switch_window()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end
hl.bind("ALT + Tab", switch_window, { desc = "Chuyển cửa sổ" })

-- Cmd + kéo chuột trái/phải: di chuyển / đổi kích thước
hl.bind(cmd("mouse:272"), hl.dsp.window.drag(),   { mouse = true })
hl.bind(cmd("mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- ── Spaces ──────────────────────────────────────────────────────────────────
hl.bind("CTRL + left",  hl.dsp.focus({ workspace = "r-1" }), { desc = "Space trái" })
hl.bind("CTRL + right", hl.dsp.focus({ workspace = "r+1" }), { desc = "Space phải" })
-- Ctrl+↑ Mission Control, Ctrl+↓ App Exposé (cửa sổ đã ẩn) — như macOS
hl.bind("CTRL + up",   hl.dsp.exec_cmd(SCRIPTS .. "/mission-control.sh"), { desc = "Mission Control" })
hl.bind("CTRL + down", hl.dsp.workspace.toggle_special("minimized"),       { desc = "Cửa sổ đã ẩn" })

-- Ctrl+số: chuyển Space (như macOS). Cmd+số để cho app (chuyển tab trình duyệt…, mackeys.lua)
for i = 1, 9 do
    hl.bind(cmd("SHIFT + " .. i),       hl.dsp.window.move({ workspace = i }))
    hl.bind("CTRL + " .. i,             hl.dsp.focus({ workspace = i })) -- Ctrl+số như macOS
end

-- ── Chụp màn hình (macOS) ───────────────────────────────────────────────────
hl.bind(cmd("SHIFT + 3"), hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh full"),     { desc = "Chụp toàn màn hình" })
hl.bind(cmd("SHIFT + 4"), hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh region"),   { desc = "Chụp vùng" })
hl.bind(cmd("SHIFT + 5"), hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh annotate"), { desc = "Chụp vùng + chú thích" })
hl.bind("Print",          hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh full"))

-- ── Phiên làm việc ──────────────────────────────────────────────────────────
-- Cmd+Ctrl+Q: khóa màn hình (hyprlock — cấu hình ở Giai đoạn 4)
hl.bind(cmd("CTRL + Q"), hl.dsp.exec_cmd("pidof hyprlock || hyprlock"), { desc = "Khóa màn hình" })
-- Cmd+Shift+Q: đăng xuất
hl.bind(cmd("SHIFT + Q"),
    hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
    { desc = "Đăng xuất" })
-- Cmd+Shift+R: nạp lại cấu hình Hyprland
hl.bind(cmd("SHIFT + R"), hl.dsp.reload_config(), { desc = "Reload Hyprland" })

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
