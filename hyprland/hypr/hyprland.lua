-- ============================================================================
--  hyprland.lua — macOS-like Hyprland (Fedora 45, Hyprland 0.57+, Lua config)
--  Nguồn: ~/.local/share/cupertino-plasma/hyprland/hypr/  →  symlink: ~/.config/hypr
--
--  Hyprland 0.57 đã bỏ hyprlang (hyprland.conf); cấu hình giờ là Lua (hl.*).
--  Kiểm tra cú pháp:  Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
--  Trong session:     hyprctl configerrors   /   hyprctl reload
-- ============================================================================

-- Cho phép require("conf.xxx") bất kể Hyprland được gọi từ đâu (kể cả -c).
local here = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
package.path = here .. "?.lua;" .. package.path

DOTFILES = os.getenv("HOME") .. "/.local/share/cupertino-plasma/hyprland"

require("conf.env")        -- biến môi trường (fcitx5, Wayland, cursor, theme)
require("conf.monitors")   -- màn hình
require("conf.look")       -- bo góc, viền, blur Frosted Glass, bóng đổ
require("conf.animations") -- đường cong Bezier kiểu macOS
require("conf.windowfx")   -- thu nhỏ vào Dock, khôi phục từ Dock, Zoom vừa vùng làm việc
require("conf.input")      -- bàn phím, touchpad
require("conf.gestures")   -- cử chỉ 3/4 ngón (tự chọn trong Cài đặt → Trackpad)
require("conf.keybinds")   -- phím tắt kiểu Linux
require("conf.mackeys")    -- lệnh cho Menu Bar (gửi phím tắt tới app)
require("conf.rules")      -- window/layer rules (fcitx5, VirtualBox, lab bảo mật)
require("conf.plugins")    -- hyprbars: 3 nút Traffic Lights bên trái
require("conf.power")      -- rút sạc: hạ tần số quét màn hình tích hợp, blur nhẹ hơn
require("conf.user")       -- cài đặt từ app Cài đặt (system.conf): chuột, bàn phím, màn hình, phím tắt
require("conf.autostart")  -- fcitx5, polkit, cliphist, quickshell
