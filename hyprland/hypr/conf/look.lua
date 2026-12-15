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

-- App X11 qua XWayland (VMware, VirtualBox…): mặc định Hyprland vẽ chúng ở độ phân giải 1x rồi phóng
-- theo scale màn hình → mờ, và VMware toàn màn hình chỉ đưa cho máy ảo 1280x800 trên màn 2560x1600@2x.
-- force_zero_scaling: app X11 vẽ đúng số điểm ảnh thật (nét, máy ảo nhận đủ độ phân giải); để UI
-- không bé tí, báo scale cho chúng: GDK_SCALE (GTK3 X11, vd. VMware) và Xft.dpi (Qt6 X11, vd.
-- VirtualBox). App GTK/Qt chạy Wayland native bỏ qua cả hai (đã thử: GTK3 & GTK4 không đổi).
hl.config({ xwayland = { force_zero_scaling = true } })
local function apply_xwayland_scale()
    local s = 1
    for _, m in ipairs(hl.get_monitors() or {}) do
        if (m.scale or 1) > s then s = m.scale end
    end
    hl.env("GDK_SCALE", tostring(math.max(1, math.floor(s + 0.01))))   -- GTK chỉ nhận số nguyên
    hl.exec_cmd("sh -c 'echo \"Xft.dpi: " .. math.floor(96 * s + 0.5) .. "\" | xrdb -merge'")
end
apply_xwayland_scale()
hl.on("hyprland.start", apply_xwayland_scale)
hl.on("monitor.added", apply_xwayland_scale)

-- NVIDIA (conf/env.lua): con trỏ phần cứng hay nhấp nháy / biến mất → vẽ con trỏ bằng phần mềm
if CUPERTINO_NVIDIA_ONLY then
    hl.config({ cursor = { no_hardware_cursors = 1 }, render = { direct_scanout = 0 } })
end

-- Laptop hai card: màn hình laptop chạy GPU Intel/AMD nhưng cổng HDMI/DP nối thẳng vào NVIDIA. Hyprland vẽ
-- trên GPU chính rồi chép khung hình sang NVIDIA (driver nvidia hay nouveau) → con trỏ phần cứng trên màn hình đó giật / nhảy cóc.
-- Có màn hình đang cắm vào NVIDIA thì vẽ con trỏ bằng phần mềm; rút ra thì trả về tự động (2).
local function nvidia_output_connected()
    local f = io.popen([[sh -c 'for c in /sys/class/drm/card*-*; do
        [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
        case "$(readlink "$c/device/device/driver" 2>/dev/null)" in *nvidia*|*nouveau*) echo yes; break ;; esac
    done' 2>/dev/null]])
    if not f then return false end
    local out = f:read("*a") or ""; f:close()
    return out:find("yes", 1, true) ~= nil
end
local function apply_hybrid_cursor()
    if CUPERTINO_NVIDIA_ONLY then return end
    pcall(hl.config, { cursor = { no_hardware_cursors = nvidia_output_connected() and 1 or 2 } })
end
apply_hybrid_cursor()
hl.on("monitor.added", apply_hybrid_cursor)
hl.on("monitor.removed", apply_hybrid_cursor)
