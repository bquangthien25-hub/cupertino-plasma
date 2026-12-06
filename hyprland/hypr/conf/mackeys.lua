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

-- Cmd+H/M/Q đã dành cho quản lý cửa sổ (keybinds.lua). Cmd+F = Tìm, Cmd+số = chuyển tab.
for _, key in ipairs({ "C", "V", "X", "Z", "A", "T", "W", "N", "R", "S", "L", "P", "O", "B", "I", "U", "K", "D", "E", "G", "Y", "F",
                       "1", "2", "3", "4", "5", "6", "7", "8", "9" }) do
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

-- ── Menu ứng dụng trên Menu Bar (Tệp / Sửa / Xem / Cửa sổ) và phím tắt dùng chung ─────
-- Quickshell gọi: hyprctl eval 'cupertino_menu("copy")'. Áp dụng cho cửa sổ đang focus,
-- cùng quy tắc terminal / app thường như phím Cmd ở trên.
local function send(mods, key, win)
    hl.dispatch(hl.dsp.send_shortcut({ mods = mods, key = key, window = win }))
end
-- mọi cửa sổ của một app (bộ lọc { class = … } của hl.get_windows không khớp được → lọc tay)
local function app_windows(cls)
    local out = {}
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.class == cls then out[#out + 1] = w end
    end
    return out
end
local function minimize(w) cupertino_minimize(w) end   -- conf/windowfx.lua: bay vào Dock rồi ẩn

-- Mục menu riêng của từng app (VS Code, trình duyệt…): Quickshell gọi
--   hyprctl eval 'cupertino_keys("CTRL+SHIFT+P")'   hoặc hợp âm 'cupertino_keys("CTRL+K CTRL+O")'
-- Chỉ nhận chuỗi đúng dạng (MOD+)*PHÍM, tối đa 3 hợp âm; mọi thứ khác bị bỏ qua.
local MODS = { CTRL = true, SHIFT = true, ALT = true, SUPER = true }
local function parse_chord(chord)
    local mods, key = {}, nil
    for tok in string.gmatch(chord, "[^+]+") do
        if key ~= nil then return nil end           -- phím thường phải đứng cuối
        if MODS[tok] then mods[#mods + 1] = tok
        elseif string.match(tok, "^[A-Za-z0-9_]+$") and #tok <= 12 then key = tok
        else return nil end
    end
    if key == nil then return nil end
    return table.concat(mods, " "), key
end
function cupertino_keys(spec)
    if type(spec) ~= "string" or #spec > 64 then return end
    local chords = {}
    for chord in string.gmatch(spec, "%S+") do
        local mods, key = parse_chord(chord)
        if mods == nil then return end
        chords[#chords + 1] = { mods, key }
    end
    if #chords == 0 or #chords > 3 then return end
    local win = hl.get_active_window()
    if win == nil then return end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. win.address }))
    for _, c in ipairs(chords) do send(c[1], c[2], win) end
end

local KEY_ACTIONS = {
    copy = "C", paste = "V", cut = "X", undo = "Z", select_all = "A", find = "F",
    new_window = "N", new_tab = "T", open = "O", close = "W", save = "S", print = "P",
}
function cupertino_menu(action)
    local win = hl.get_active_window()
    -- chọn từ Menu Bar: trả focus bàn phím về đúng cửa sổ app trước khi gửi phím tắt
    if win then hl.dispatch(hl.dsp.focus({ window = "address:" .. win.address })) end
    if KEY_ACTIONS[action] then
        if win then mac_key(KEY_ACTIONS[action])() end
        return
    end
    if win == nil and action ~= "show_all" then return end
    local term = is_terminal(win)
    if action == "redo" then
        if not term then send("CTRL SHIFT", "Z", win) end
    elseif action == "settings" then
        if not term then send("CTRL", "comma", win) end
    elseif action == "zoom_in" then
        send(term and "CTRL SHIFT" or "CTRL", "equal", win)
    elseif action == "zoom_out" then
        send(term and "CTRL SHIFT" or "CTRL", "minus", win)
    elseif action == "actual_size" then
        if term then send("CTRL SHIFT", "BackSpace", win) else send("CTRL", "0", win) end
    elseif action == "help" then
        send("", "F1", win)
    elseif action == "minimize" then
        minimize(win)
    elseif action == "zoom" then
        cupertino_zoom(win)                  -- conf/windowfx.lua: vừa vùng làm việc, bấm lại trả cỡ cũ
    elseif action == "fullscreen" then
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle", window = "address:" .. win.address }))
    elseif action == "center" then
        hl.dispatch(hl.dsp.window.center({ window = "address:" .. win.address }))
    elseif action == "hide" then             -- ẩn mọi cửa sổ của ứng dụng
        for _, w in ipairs(app_windows(win.class)) do minimize(w) end
    elseif action == "hide_others" then      -- ẩn cửa sổ của app khác trên Space này
        local ws = win.workspace and win.workspace.id
        for _, w in ipairs(hl.get_windows() or {}) do
            if w.class ~= win.class and w.workspace and w.workspace.id == ws and w.mapped then minimize(w) end
        end
    elseif action == "show_all" then         -- đưa mọi cửa sổ đã ẩn về Space hiện tại
        local cur = hl.get_active_workspace()
        local last
        for _, w in ipairs(hl.get_workspace_windows("special:minimized") or {}) do
            hl.dispatch(hl.dsp.window.move({ workspace = cur and cur.id or 1, follow = false, window = "address:" .. w.address }))
            last = w
        end
        -- như macOS: cửa sổ vừa hiện lại được đưa lên trước và nhận focus
        if last then hl.dispatch(hl.dsp.focus({ window = "address:" .. last.address })) end
    elseif action == "quit" then             -- thoát ứng dụng: đóng mọi cửa sổ của app (như macOS)
        for _, w in ipairs(app_windows(win.class)) do
            hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address }))
        end
    end
end

-- Phím tắt khớp với menu: ⌘, Cài đặt · ⌘+ / ⌘− / ⌘0 phóng to, thu nhỏ, kích thước thực
hl.bind("SUPER + comma", function() cupertino_menu("settings") end)
hl.bind("SUPER + equal", function() cupertino_menu("zoom_in") end)
hl.bind("SUPER + plus",  function() cupertino_menu("zoom_in") end)
hl.bind("SUPER + minus", function() cupertino_menu("zoom_out") end)
hl.bind("SUPER + 0",     function() cupertino_menu("actual_size") end)
