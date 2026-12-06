-- Lớp phím Command kiểu macOS, làm ngay trong Hyprland (không cần input-remapper):
--   Ứng dụng GUI:  Cmd+<phím>  → Ctrl+<phím>
--   Terminal:      Cmd+C/V/T/W/N → Ctrl+Shift+<phím> (copy/paste/tab… của kitty),
--                  còn Ctrl+C vẫn là SIGINT như bình thường.
-- Lý do: input-remapper không phân biệt được cửa sổ đang focus; Hyprland thì có.

local TERMINALS = {
    ["kitty"] = true, ["Alacritty"] = true, ["foot"] = true, ["footclient"] = true,
    ["org.wezfurlong.wezterm"] = true, ["com.mitchellh.ghostty"] = true,
    ["org.gnome.Ptyxis"] = true, ["org.gnome.Console"] = true,
}
-- Phím có nghĩa trong terminal khi đổi sang Ctrl+Shift
local TERM_KEYS = { C = true, V = true, T = true, W = true, N = true, F = true }

local function is_terminal(win)
    return win ~= nil and TERMINALS[win.class] == true
end

local function mac_key(key)
    return function()
        local win = hl.get_active_window()
        if win == nil then return end
        if is_terminal(win) then
            if TERM_KEYS[key] then
                hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = key, window = win }))
            end
        else
            hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL", key = key, window = win }))
        end
    end
end

-- Cmd+H/M/Q/F đã dành cho quản lý cửa sổ (keybinds.lua). Tìm kiếm: dùng Ctrl+F.
for _, key in ipairs({ "C", "V", "X", "Z", "A", "T", "W", "N", "R", "S", "L", "P", "O", "B", "I", "U", "K", "D", "E", "G", "Y" }) do
    hl.bind("SUPER + " .. key, mac_key(key))
end

-- Cmd+Shift+Z: Redo
hl.bind("SUPER + SHIFT + Z", function()
    local win = hl.get_active_window()
    if win and not is_terminal(win) then
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "Z", window = win }))
    end
end)
-- Cmd+Shift+T: mở lại tab vừa đóng (trình duyệt)
hl.bind("SUPER + SHIFT + T", function()
    local win = hl.get_active_window()
    if win and not is_terminal(win) then
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "T", window = win }))
    end
end)
-- Cmd+←/→: đầu/cuối dòng, Cmd+↑/↓: đầu/cuối tài liệu; Cmd+Backspace: xóa cả từ đầu dòng
local nav = {
    { "left", "", "Home" }, { "right", "", "End" },
    { "up", "CTRL", "Home" }, { "down", "CTRL", "End" },
}
for _, n in ipairs(nav) do
    hl.bind("SUPER + " .. n[1], function()
        local win = hl.get_active_window()
        if win then hl.dispatch(hl.dsp.send_shortcut({ mods = n[2], key = n[3], window = win })) end
    end)
end
hl.bind("SUPER + BackSpace", function()
    local win = hl.get_active_window()
    if win == nil then return end
    if is_terminal(win) then -- Ctrl+U: xóa từ con trỏ về đầu dòng trong shell
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL", key = "U", window = win }))
    else                     -- chọn tới đầu dòng rồi xóa
        hl.dispatch(hl.dsp.send_shortcut({ mods = "SHIFT", key = "Home", window = win }))
        hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = "BackSpace", window = win }))
    end
end)
