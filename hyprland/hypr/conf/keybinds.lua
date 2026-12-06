-- Phím tắt chuẩn macOS. CMD = SUPER (= phím Alt vật lý sát Space nhờ
-- kb_options altwin:swap_lalt_lwin). OPT = ALT (= phím Win vật lý).

local CMD      = "SUPER"
local SCRIPTS  = DOTFILES .. "/scripts"
local terminal = "kitty"

local function cmd(keys) return CMD .. " + " .. keys end

-- ── Ứng dụng ────────────────────────────────────────────────────────────────
hl.bind(cmd("space"),  hl.dsp.exec_cmd(SCRIPTS .. "/spotlight.sh"),  { desc = "Spotlight" })
hl.bind(cmd("Return"), hl.dsp.exec_cmd(terminal),                    { desc = "Terminal" })
hl.bind(cmd("SHIFT + V"), hl.dsp.exec_cmd(SCRIPTS .. "/clipboard-history.sh"), { desc = "Lịch sử clipboard" })

-- ── Cửa sổ ──────────────────────────────────────────────────────────────────
-- Cmd+Q: đóng hẳn ứng dụng (gửi yêu cầu đóng lịch sự, như killactive)
hl.bind(cmd("Q"), hl.dsp.window.close(), { desc = "Thoát ứng dụng" })
-- Cmd+Option+Esc: Force Quit (SIGKILL)
hl.bind(cmd("ALT + Escape"), hl.dsp.window.kill(), { desc = "Force Quit" })
-- Cmd+W (đóng tab) nằm trong conf/mackeys.lua vì phụ thuộc loại ứng dụng.

-- Cmd+H: ẩn cửa sổ xuống Dock (special:minimized, không đi theo)
hl.bind(cmd("H"), hl.dsp.window.move({ workspace = "special:minimized", follow = false }), { desc = "Ẩn cửa sổ" })
-- Cmd+M: phóng to / trả lại (maximize, vẫn giữ thanh menu & dock)
hl.bind(cmd("M"), hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { desc = "Phóng to" })
-- Cmd+F: phóng to tối đa (= "fullscreen, 1"), vẫn giữ Top Bar & Dock — như nút xanh hyprbars
hl.bind(cmd("F"), hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { desc = "Phóng to tối đa" })
-- Cmd+Ctrl+F: toàn màn hình thật như macOS
hl.bind(cmd("CTRL + F"), hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { desc = "Toàn màn hình" })
-- Cmd+Shift+F: thả nổi / xếp lát
hl.bind(cmd("SHIFT + F"), hl.dsp.window.float({ action = "toggle" }), { desc = "Thả nổi" })

-- Cmd+Tab / Option+Tab: chuyển cửa sổ và đưa lên trên cùng
local function switch_window()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end
hl.bind(cmd("Tab"),  switch_window, { desc = "Chuyển cửa sổ" })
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

for i = 1, 9 do
    hl.bind(cmd(tostring(i)),           hl.dsp.focus({ workspace = i }))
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
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), hw)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      hw)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  hw)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  hw)
hl.bind("XF86KbdBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -d '*::kbd_backlight' set +1"),     hw)
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("brightnessctl -d '*::kbd_backlight' set 1-"),     hw)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
