-- Cử chỉ touchpad tự chọn (System Settings → Trackpad → Cử chỉ).
-- Mỗi ô "<số ngón>.<hướng>" gắn một hành động; lưu trong ~/.config/cupertino-plasma/system.conf
-- dạng  gesture.3.up=mission_control . Đổi cử chỉ thì Hyprland nạp lại cấu hình
-- (scripts/system-settings.sh) vì cử chỉ chỉ đăng ký được lúc đọc cấu hình.

local CONF    = os.getenv("HOME") .. "/.config/cupertino-plasma/system.conf"
local SCRIPTS = DOTFILES .. "/scripts"

-- Mặc định giống macOS
local DEFAULTS = {
    ["3.left"] = "spaces",          ["3.right"] = "spaces",
    ["3.up"]   = "mission_control", ["3.down"]  = "hidden_windows",
    ["3.pinchin"] = "none",         ["3.pinchout"] = "none",
    ["4.left"] = "spaces",          ["4.right"] = "spaces",
    ["4.up"]   = "mission_control", ["4.down"]  = "hidden_windows",
    ["4.pinchin"] = "launchpad",    ["4.pinchout"] = "none",
}

local function run(cmd) return function() hl.exec_cmd(cmd) end end
local function dsp(d) return function() hl.dispatch(d) end end
local function on_active(fn) return function() local w = hl.get_active_window(); if w then fn(w) end end end

-- Hành động gọi một lần khi cử chỉ kết thúc
local ACTIONS = {
    mission_control = run(SCRIPTS .. "/mission-control.sh"),
    launchpad       = run("quickshell ipc call launchpad toggle"),
    spotlight       = run(SCRIPTS .. "/spotlight.sh"),
    notifications   = run("quickshell ipc call notificationcenter toggle"),
    control_center  = run("quickshell ipc call controlcenter toggle"),
    prev_space      = function() cupertino_space("r-1") end,
    next_space      = function() cupertino_space("r+1") end,
    close_window    = on_active(function(w) cupertino_close(w) end),
    minimize        = on_active(function(w) cupertino_minimize(w) end),
    zoom            = on_active(function(w) cupertino_zoom(w) end),
    fullscreen      = dsp(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })),
    terminal        = run("kitty"),
    screenshot      = run(SCRIPTS .. "/macos-screenshot.sh region"),
    lock            = run("pidof hyprlock || hyprlock"),
    -- Lùi / Tiến trong mọi app (trình duyệt, Tệp, Cài đặt, VS Code…): Alt+← / Alt+→ như nút Back.
    -- Hai ngón do libinput gửi thành cuộn, không bắt được ở đây; Firefox / Chrome tự lo vuốt 2 ngón.
    back            = on_active(function(w) hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "left", window = w })) end),
    forward         = on_active(function(w) hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "right", window = w })) end),
}

local function read_conf()
    local t = {}
    local f = io.open(CONF, "r")
    if not f then return t end
    for line in f:lines() do
        local k, v = string.match(line, "^gesture%.([34]%.%a+)=([%w_]+)$")
        if k then t[k] = v end
    end
    f:close()
    return t
end

local conf = read_conf()
-- Hiệu ứng khối lập phương (Cài đặt → Hiệu ứng, mặc định bật): vuốt ngang đổi Space một lần
-- khi nhấc tay để khối xoay; tắt thì Space trượt bám tay 1:1 như macOS.
local CUBE = true
do
    local f = io.open(CONF, "r")
    if f then
        for line in f:lines() do if line == "fx.cube=0" then CUBE = false end end
        f:close()
    end
end
local function pick(slot)
    local v = conf[slot] or DEFAULTS[slot]
    if v ~= "none" and v ~= "spaces" and v ~= "hidden_windows" and ACTIONS[v] == nil then v = DEFAULTS[slot] end
    return v
end

local function bind(fingers, dir, act)
    if act == "none" then return end
    if act == "hidden_windows" then          -- kéo cửa sổ đã ẩn ra, bám tay
        hl.gesture({ fingers = fingers, direction = dir, action = "special", workspace_name = "minimized" })
    elseif act == "spaces" then              -- một chiều: chuyển một Space
        local d = (dir == "left") and "r+1" or "r-1"
        hl.gesture({ fingers = fingers, direction = dir, action = function() cupertino_space(d) end })
    else
        hl.gesture({ fingers = fingers, direction = dir, action = ACTIONS[act] })
    end
end

for _, fingers in ipairs({ 3, 4 }) do
    local l, r = pick(fingers .. ".left"), pick(fingers .. ".right")
    if l == "spaces" and r == "spaces" and not CUBE then
        -- cả hai chiều là Space: lướt giữa các Space bám tay 1:1 như macOS
        hl.gesture({ fingers = fingers, direction = "horizontal", action = "workspace" })
    else
        bind(fingers, "left", l)
        bind(fingers, "right", r)
    end
    for _, dir in ipairs({ "up", "down", "pinchin", "pinchout" }) do
        bind(fingers, dir, pick(fingers .. "." .. dir))
    end
end
