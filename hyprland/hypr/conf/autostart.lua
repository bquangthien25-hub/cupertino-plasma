-- Tự khởi chạy khi vào session Hyprland (tương đương exec-once).
-- Lưu ý: KHÔNG export biến IM (XMODIFIERS, QT_IM_MODULE…) vào systemd --user
-- để không ảnh hưởng ibus của GNOME. fcitx5 thừa hưởng env từ Hyprland.

hl.on("hyprland.start", function()
    -- Portal / D-Bus biết đây là Hyprland (chỉ các biến an toàn cho session khác).
    -- Rồi bật graphical-session.target (qua hyprland-macos-session.target) để
    -- xdg-desktop-portal chạy được: theme/dark mode/vị trí nút cho app, hộp thoại
    -- mở file, chia sẻ màn hình. Session "Hyprland" thường không tự bật target này.
    -- (hypr-appearance.sh trước: ghi giao diện macOS vào keyfile GSettings RIÊNG của
    --  Hyprland để portal-gtk đọc đúng ngay khi khởi động; restart portal-gtk phòng khi
    --  nó đã chạy từ trước với giá trị cũ.)
    hl.exec_cmd("sh -c '" .. DOTFILES .. "/scripts/hypr-appearance.sh; dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE && systemctl --user try-restart xdg-desktop-portal-gtk.service; systemctl --user start hyprland-macos-session.target'")

    hl.exec_cmd("hyprctl setcursor macOS 24")
    hl.exec_cmd("fcitx5 -d --replace")                       -- bộ gõ tiếng Việt
    hl.exec_cmd("systemctl --user start hyprpolkitagent")    -- hộp thoại xác thực
    hl.exec_cmd("wl-paste --type text  --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Giao diện macOS (Quickshell, Giai đoạn 3) — chỉ chạy khi đã có cấu hình.
    hl.exec_cmd("sh -c '[ -f \"$HOME/.config/quickshell/shell.qml\" ] && exec quickshell'")
    -- Hình nền (hyprpaper, ảnh ở ~/.config/cupertino-plasma/wallpaper.conf) + idle/khoá màn hình (Giai đoạn 4).
    -- ensure-wallpaper.sh: tạo/sửa ~/.config/cupertino-plasma/wallpaper.conf nếu thiếu hoặc
    -- ảnh không còn, vì hyprpaper/hyprlock dừng hẳn khi file nguồn lỗi.
    hl.exec_cmd("sh -c '" .. DOTFILES .. "/scripts/ensure-wallpaper.sh; exec hyprpaper'")
    hl.exec_cmd("hypridle")
end)

-- Thoát Hyprland: tắt graphical-session.target để không rò sang phiên GNOME sau đó.
hl.on("hyprland.shutdown", function()
    os.execute("systemctl --user stop hyprland-macos-session.target graphical-session.target")
end)
