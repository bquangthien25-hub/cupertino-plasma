-- Bàn phím + touchpad + cử chỉ 3 ngón bám tay 1:1.

-- Kiểu bàn phím của hệ thống (chọn lúc cài Fedora / localectl), không ép "us":
-- máy bàn phím Đức, Pháp, Nhật… gõ đúng ký tự in trên phím.
local function system_keyboard()
    local f = io.open("/etc/X11/xorg.conf.d/00-keyboard.conf", "r")
    if not f then return "us", "" end
    local s = f:read("a"); f:close()
    local layout  = string.match(s, '"XkbLayout"%s+"([%w_,%-]+)"') or "us"
    local variant = string.match(s, '"XkbVariant"%s+"([%w_,%-]*)"') or ""
    return layout, variant
end
local KB_LAYOUT, KB_VARIANT = system_keyboard()
CUPERTINO_KB = { layout = KB_LAYOUT, variant = KB_VARIANT }   -- conf/autostart.lua: bàn phím của fcitx5

hl.config({
    input = {
        kb_layout  = KB_LAYOUT,
        kb_variant = KB_VARIANT,
        kb_options = "",                 -- phím giữ đúng như in trên bàn phím (không đổi Alt ⇄ Win)

        repeat_rate  = 35,
        repeat_delay = 300,

        follow_mouse = 2,                -- như macOS: bấm mới focus (lăn chuột vẫn vào cửa sổ dưới con trỏ)
        float_switch_override_focus = 0,
        sensitivity  = 0,
        accel_profile = "adaptive",

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            disable_while_typing = true,
            scroll_factor        = 0.8,
            clickfinger_behavior = true, -- click 2 ngón = chuột phải như macOS
            drag_lock            = 0,
        },
    },

    gestures = {
        workspace_swipe_invert             = true,  -- hướng tự nhiên kiểu macOS
        workspace_swipe_distance           = 700,   -- quãng vuốt ≈ một Space (1:1)
        workspace_swipe_cancel_ratio       = 0.2,
        workspace_swipe_min_speed_to_force = 15,
        workspace_swipe_create_new         = false,
        workspace_swipe_direction_lock     = true,
        workspace_swipe_forever            = false,
    },
})

-- Cử chỉ 3/4 ngón: conf/gestures.lua (người dùng tự chọn trong Cài đặt → Trackpad)
