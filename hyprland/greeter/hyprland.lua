-- Hyprland tối giản làm nền cho màn hình đăng nhập Cupertino (greeter/run.sh chạy file này).
-- Chỉ có Quickshell (greeter/shell.qml): mỗi màn hình một lớp phủ, ô đăng nhập ở màn hình chính.
-- Quickshell thoát (đã đăng nhập) → thoát Hyprland → greetd mở phiên của người dùng.
local here = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"

-- mode + scale ưu tiên của từng màn hình: HiDPI đúng tỉ lệ như trong phiên
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = "rgb(101014)",
        key_press_enables_dpms   = true,
        mouse_move_enables_dpms  = true,
    },
    ecosystem = {
        no_update_news   = true,    -- không bật cửa sổ "Hyprland đã cập nhật" ở màn hình đăng nhập
        no_donation_nag  = true,
    },
    animations = { enabled = false },   -- hiệu ứng do QML tự vẽ
    general = { border_size = 0, gaps_in = 0, gaps_out = 0 },
    decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },
    cursor = { inactive_timeout = 0 },
    input = {
        kb_layout = os.getenv("XKB_DEFAULT_LAYOUT") or "us",
        touchpad = { natural_scroll = true, tap_to_click = true },
    },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Adwaita 24")
    hl.exec_cmd("sh -c 'quickshell -p \"" .. here .. "\"; hyprctl dispatch \"hl.dsp.exit()\"'")
end)
