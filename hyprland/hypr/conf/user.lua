-- Cài đặt người dùng từ app Cài đặt (Quickshell): ~/.config/cupertino-plasma/system.conf
-- (do scripts/system-settings.sh ghi, dạng khoá=giá trị). Nạp SAU các tệp conf khác để
-- ghi đè mặc định. App Cài đặt gọi `hyprctl eval 'cupertino_user_apply()'` để áp dụng ngay.
-- Mọi giá trị được kiểm tra lại ở đây — tệp hỏng / sửa tay sai thì bỏ qua khoá đó.

local CONF = os.getenv("HOME") .. "/.config/cupertino-plasma/system.conf"
local SCRIPTS = DOTFILES .. "/scripts"

local function read_conf()
    local t = {}
    local f = io.open(CONF, "r")
    if not f then return t end
    for line in f:lines() do
        local k, v = string.match(line, "^([%w%._%-]+)=(.*)$")
        if k and #v <= 64 then t[k] = v end
    end
    f:close()
    return t
end

local function bool(v)
    if v == "1" then return true elseif v == "0" then return false end
    return nil
end
local function num(v, lo, hi)
    local n = tonumber(v)
    if n and n >= lo and n <= hi then return n end
    return nil
end

-- ── Phím tắt đổi được (mặc định khớp conf/keybinds.lua; "none" = không có) ─────────────
local SHORTCUTS = {
    spotlight           = { "SUPER + space",       hl.dsp.exec_cmd(SCRIPTS .. "/spotlight.sh") },
    launchpad           = { "SUPER + A",           hl.dsp.exec_cmd("quickshell ipc call launchpad toggle") },
    mission_control     = { "SUPER + Tab",         hl.dsp.exec_cmd(SCRIPTS .. "/mission-control.sh") },
    terminal            = { "CTRL + ALT + T",      hl.dsp.exec_cmd("ptyxis --new-window") },
    clipboard           = { "SUPER + V",           hl.dsp.exec_cmd(SCRIPTS .. "/clipboard-history.sh") },
    screenshot_full     = { "Print",               hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh full") },
    screenshot_region   = { "SHIFT + Print",       hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh region") },
    screenshot_annotate = { "CTRL + SHIFT + Print", hl.dsp.exec_cmd(SCRIPTS .. "/macos-screenshot.sh annotate") },
    emoji               = { "SUPER + period",      hl.dsp.exec_cmd(SCRIPTS .. "/emoji-picker.sh") },
    screen_record       = { "SUPER + ALT + R",     hl.dsp.exec_cmd(SCRIPTS .. "/screen-record.sh toggle") },
    lock                = { "SUPER + L",           hl.dsp.exec_cmd("pidof hyprlock || hyprlock") },
    force_quit          = { "CTRL + ALT + Escape", hl.dsp.window.kill() },
}
-- tổ hợp đang gắn cho từng hành động (để áp dụng lại nhiều lần không bị trùng)
CUPERTINO_BOUND = CUPERTINO_BOUND or {}

local function valid_combo(v)
    if type(v) ~= "string" or #v > 48 then return false end
    local mods, key = string.match(v, "^(.-)%s*([%w_]+)$")
    if not key or #key > 16 then return false end
    local n = 0
    for m in string.gmatch(mods, "([%w]+)%s*%+%s*") do
        if not (m == "SUPER" or m == "CTRL" or m == "SHIFT" or m == "ALT") then return false end
        n = n + 1
    end
    -- phải có ít nhất một phím bổ trợ, và mọi thứ trước phím chính đều là "MOD + "
    return n >= 1 and n <= 3 and string.gsub(mods, "%u+%s*%+%s*", "") == ""
end

local function apply_shortcuts(c)
    for name, def in pairs(SHORTCUTS) do
        local want = c["shortcut." .. name]
        if want ~= nil and want ~= "none" and not valid_combo(want) then want = nil end
        if want == nil then want = def[1] end           -- mặc định
        if want == "none" then want = nil end
        local cur = CUPERTINO_BOUND[name]
        if cur == nil and CUPERTINO_BOUND[name .. "#init"] == nil then cur = def[1] end
        if cur ~= want then
            if cur then pcall(hl.unbind, cur) end
            if want then pcall(hl.bind, want, def[2], { desc = name }) end
        end
        CUPERTINO_BOUND[name] = want
        CUPERTINO_BOUND[name .. "#init"] = true
    end
end

-- Mặc định (khớp conf/input.lua): khoá bị bỏ khỏi system.conf thì quay về giá trị này ngay
local INPUT_DEFAULTS = {
    sensitivity = 0, accel_profile = "adaptive", natural_scroll = false, repeat_rate = 35, repeat_delay = 300,
}
local TOUCHPAD_DEFAULTS = {
    natural_scroll = true, tap_to_click = true, disable_while_typing = true, clickfinger_behavior = true, scroll_factor = 0.8,
}
local function pick(v, def) if v == nil then return def end return v end

local function apply_input(c)
    local ap = c["input.accel_profile"]
    local input = {
        sensitivity    = pick(num(c["input.sensitivity"], -1, 1), INPUT_DEFAULTS.sensitivity),
        accel_profile  = (ap == "flat" or ap == "adaptive") and ap or INPUT_DEFAULTS.accel_profile,
        natural_scroll = pick(bool(c["input.natural_scroll"]), INPUT_DEFAULTS.natural_scroll),
        repeat_rate    = math.floor(pick(num(c["input.repeat_rate"], 10, 80), INPUT_DEFAULTS.repeat_rate)),
        repeat_delay   = math.floor(pick(num(c["input.repeat_delay"], 150, 1000), INPUT_DEFAULTS.repeat_delay)),
        touchpad = {
            natural_scroll       = pick(bool(c["touchpad.natural_scroll"]), TOUCHPAD_DEFAULTS.natural_scroll),
            tap_to_click         = pick(bool(c["touchpad.tap_to_click"]), TOUCHPAD_DEFAULTS.tap_to_click),
            disable_while_typing = pick(bool(c["touchpad.disable_while_typing"]), TOUCHPAD_DEFAULTS.disable_while_typing),
            clickfinger_behavior = pick(bool(c["touchpad.clickfinger_behavior"]), TOUCHPAD_DEFAULTS.clickfinger_behavior),
            scroll_factor        = pick(num(c["touchpad.scroll_factor"], 0.2, 2), TOUCHPAD_DEFAULTS.scroll_factor),
        },
    }
    pcall(hl.config, { input = input })
end

local function apply_monitors(c)
    local mons = {}
    for k, v in pairs(c) do
        local name, field = string.match(k, "^monitor%.([%w_%-]+)%.(%a+)$")
        if name and #name <= 32 then
            mons[name] = mons[name] or {}
            if field == "mode" and (v == "preferred" or v == "highrr" or v == "highres"
                    or string.match(v, "^%d%d%d%d?%d?x%d%d%d%d?%d?@%d%d%d?$")
                    or string.match(v, "^%d%d%d%d?%d?x%d%d%d%d?%d?@%d%d%d?%.%d%d?%d?$")) then
                mons[name].mode = v
            elseif field == "scale" and (v == "auto" or num(v, 0.5, 3)) then
                mons[name].scale = v == "auto" and "auto" or tonumber(v)
            end
        end
    end
    -- màn hình vừa bị bỏ cài đặt riêng → về mặc định (như conf/monitors.lua)
    for name in pairs(CUPERTINO_MONS or {}) do
        if not (mons[name] and (mons[name].mode or mons[name].scale)) then
            pcall(hl.monitor, { output = name, mode = cupertino_power_mode(name, "preferred"), position = "auto", scale = "auto" })
        end
    end
    CUPERTINO_MONS = {}
    for name, m in pairs(mons) do
        if m.mode or m.scale then
            pcall(hl.monitor, { output = name, mode = cupertino_power_mode(name, m.mode or "preferred"), position = "auto", scale = m.scale or "auto" })
            CUPERTINO_MONS[name] = true
        end
    end
    -- màn hình tích hợp chưa có cài đặt riêng: vẫn hạ / trả tần số theo pin (conf/power.lua)
    for _, mon in ipairs(hl.get_monitors() or {}) do
        if not CUPERTINO_MONS[mon.name] then
            local want = cupertino_power_mode(mon.name, "preferred")
            if want ~= "preferred" or CUPERTINO_POWER_LOWERED[mon.name] then
                pcall(hl.monitor, { output = mon.name, mode = want, position = "auto", scale = "auto" })
            end
            CUPERTINO_POWER_LOWERED[mon.name] = want ~= "preferred" or nil
        end
    end
end
CUPERTINO_POWER_LOWERED = {}

-- conf/power.lua: cắm / rút sạc → áp lại tần số quét (đọc lại system.conf)
function cupertino_apply_monitors() apply_monitors(read_conf()) end

local function apply_night(c)
    local on = bool(c["night.enabled"])
    if on == nil then return end
    local t = num(c["night.temperature"], 2500, 6500) or 4500
    if on then
        hl.exec_cmd("sh -c 'command -v hyprsunset >/dev/null || exit 0; pkill -x hyprsunset; exec hyprsunset -t " .. math.floor(t) .. "'")
    else
        hl.exec_cmd("pkill -x hyprsunset")
    end
end

-- Hiệu ứng kiểu Compiz (conf/windowfx.lua). fx.cube còn đổi cách vuốt → system-settings.sh nạp lại.
local function apply_fx(c)
    CUPERTINO_FX = { cube = bool(c["fx.cube"]) ~= false }
end

function cupertino_user_apply()
    local c = read_conf()
    CUPERTINO_CONF = c
    cupertino_power_refresh()   -- conf/power.lua: Cài đặt → Pin → Tiết kiệm điện khi dùng pin
    apply_fx(c)
    apply_input(c)
    apply_monitors(c)
    apply_shortcuts(c)
    apply_night(c)
end

-- Ghi phím tắt mới trong app Cài đặt: chuyển sang submap trống để mọi phím tắt của Hyprland
-- tạm nhường cho app (⌘Space… không bị bắt mất). Thoát: cupertino_record(false), hoặc tự
-- thoát bằng ⌘Esc nếu app Cài đặt gặp sự cố.
hl.define_submap("cupertino_record", function()
    hl.bind("SUPER + Escape", hl.dsp.submap("reset"))
end)
function cupertino_record(on)
    hl.dispatch(hl.dsp.submap(on and "cupertino_record" or "reset"))
end

cupertino_user_apply()
