-- Thẩm mỹ macOS Sonoma/Sequoia: bo góc 12px, viền 1px kính mờ, bóng mềm,
-- blur Frosted Glass 2 pass (nhẹ cho Intel iGPU, không đánh thức GPU rời).

hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 10,
        border_size = 1,
        col = {
            active_border   = "rgba(ffffff40)", -- viền sáng mảnh như cửa sổ macOS
            inactive_border = "rgba(ffffff1a)",
        },
        resize_on_border       = true,  -- kéo mép để đổi kích thước như macOS
        extend_border_grab_area = 12,
        hover_icon_on_border   = true,
        layout                 = "dwindle",
        allow_tearing          = false,
        snap = {
            enabled       = true,       -- cửa sổ nổi hít vào mép/cửa sổ khác
            window_gap    = 10,
            monitor_gap   = 10,
        },
    },

    decoration = {
        rounding       = 12,
        rounding_power = 2.5,           -- góc "squircle" gần với Apple hơn

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled        = true,
            range          = 16,   -- 24 → 16: nhẹ GPU hơn ở 165 Hz, nhìn gần như nhau
            render_power   = 3,
            offset         = "0 6",
            color          = "rgba(00000059)",
            color_inactive = "rgba(00000033)",
        },

        blur = {
            enabled           = true,
            size              = 6,
            passes            = 2,
            vibrancy          = 0.2,
            vibrancy_darkness = 0.1,
            noise             = 0.015,
            contrast          = 1.0,
            brightness        = 1.0,
            new_optimizations = true,   -- cache blur nền → tiết kiệm GPU/pin
            xray              = false,
            popups            = true,   -- menu ngữ cảnh mờ kiểu macOS
            input_methods     = false,  -- popup ứng viên fcitx5 KHÔNG bị làm mờ
            special           = false,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        background_color        = "rgb(1c1c1e)", -- macOS dark gray khi chưa có wallpaper
        font_family             = "Inter",
        focus_on_activate       = false, -- app xin kích hoạt không tự kéo sang Space khác (conf/windowfx.lua: window.urgent)
        animate_manual_resizes  = false,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms  = true,
        vrr                     = 0,     -- tắt VRR: tiết kiệm pin, tránh nháy
    },

    cursor = {
        hide_on_key_press = false,
        no_warps          = true,   -- như macOS: mở / focus cửa sổ không kéo con trỏ đi chỗ khác
    },
})

-- Direct scanout (cửa sổ toàn màn hình đi thẳng ra màn hình, bỏ bước compose): CHỈ cho game
-- (2 = tự bật khi app báo content-type "game"). Để 1 thì video toàn màn hình trên YouTube… làm
-- màn hình đen, đứng hình 1–2 s rồi lỗi: buffer video khác định dạng buffer của Hyprland (Intel:
-- XR24 CCS) nên mỗi lần bật/tắt scanout (thanh điều khiển video hiện/ẩn) phải modeset lại.
hl.config({ render = { direct_scanout = 2 } })

-- Như GNOME/KDE: KHÔNG tự chuyển màn hình sang HDR / dải màu rộng khi có app toàn màn hình.
-- Hyprland mặc định cm_auto_hdr = 1, use_fp16 = 2 (tự động): Chrome xem YouTube toàn màn hình trên
-- màn hình hỗ trợ HDR (OLED laptop) → đổi chế độ màn hình = modeset → đen 1–3 s lúc vào và lúc ra.
hl.config({ render = { cm_auto_hdr = 0, use_fp16 = 0 } })

-- NVIDIA (conf/env.lua): con trỏ phần cứng hay nhấp nháy / biến mất → vẽ con trỏ bằng phần mềm
if CUPERTINO_NVIDIA_ONLY then
    hl.config({ cursor = { no_hardware_cursors = 1 }, render = { direct_scanout = 0 } })
end
