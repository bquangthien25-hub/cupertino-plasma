-- Bàn phím + touchpad + cử chỉ 3 ngón bám tay 1:1.

hl.config({
    input = {
        kb_layout  = "us",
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
