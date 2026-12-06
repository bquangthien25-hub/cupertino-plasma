-- Bàn phím kiểu Mac + touchpad + cử chỉ 3 ngón bám tay 1:1.

hl.config({
    input = {
        kb_layout  = "us",
        -- Hoán đổi Left Alt ⇄ Left Super: phím sát Space (vật lý Alt) trở thành
        -- Command (SUPER), ngón cái bấm phím tắt như MacBook.
        kb_options = "altwin:swap_lalt_lwin",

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

-- Vuốt 3 ngón trái/phải: lướt giữa các Spaces, bám tay 1:1.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Vuốt 3 ngón lên: Mission Control (overview do Quickshell cung cấp, Giai đoạn 3).
hl.gesture({
    fingers   = 3,
    direction = "up",
    action    = function() hl.exec_cmd(DOTFILES .. "/scripts/mission-control.sh") end,
})

-- Vuốt 3 ngón xuống: App Exposé ≈ hiện các cửa sổ đã ẩn (Cmd+H) trong special:minimized.
hl.gesture({ fingers = 3, direction = "down", action = "special", workspace_name = "minimized" })

-- ── 4 ngón (Trackpad macOS mặc định dùng 3 HOẶC 4 ngón — hỗ trợ cả hai) ──────
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
hl.gesture({
    fingers   = 4,
    direction = "up",
    action    = function() hl.exec_cmd(DOTFILES .. "/scripts/mission-control.sh") end,
})
hl.gesture({ fingers = 4, direction = "down", action = "special", workspace_name = "minimized" })
-- Chụm 4 ngón (ngón cái + 3 ngón) vào: Launchpad, như macOS
hl.gesture({
    fingers   = 4,
    direction = "pinchin",
    action    = function() hl.exec_cmd("quickshell ipc call launchpad toggle") end,
})
