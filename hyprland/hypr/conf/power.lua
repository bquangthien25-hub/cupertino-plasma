-- Tiết kiệm pin khi rút sạc (Cài đặt → Pin → "Tiết kiệm điện khi dùng pin", mặc định bật):
--   · màn hình tích hợp đang để tần số cao (165 Hz…) → tạm về ~60 Hz; cắm sạc lại → trả đúng tần số đã chọn.
--     Người dùng TỰ chọn 60 Hz (hay thấp hơn) thì không bao giờ đổi.
--   · blur 2 lớp → 1 lớp (nhìn gần như nhau, GPU nhẹ hơn mỗi khung hình).
-- Đọc trạng thái pin từ /sys vài giây một lần, ngay trong Hyprland: không tạo tiến trình nào.
-- Cài đặt màn hình (conf/user.lua) gọi cupertino_power_mode() để biết chế độ thật sự cần đặt.

local SYS = "/sys/class/power_supply/"

local function read(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local v = f:read("*l"); f:close()
    return v
end

-- Pin của máy (đọc tên thư mục một lần khi nạp cấu hình; máy bàn: không có → luôn coi như cắm điện)
local BATTERIES = {}
do
    local p = io.popen("ls " .. SYS .. " 2>/dev/null")
    if p then
        for name in p:lines() do
            if read(SYS .. name .. "/type") == "Battery" and read(SYS .. name .. "/scope") ~= "Device" then
                BATTERIES[#BATTERIES + 1] = name
            end
        end
        p:close()
    end
end

-- Đang chạy pin = có pin đang xả. Không dựa vào adapter: sạc USB-C mỗi máy đặt tên một kiểu.
local function on_battery()
    for _, b in ipairs(BATTERIES) do
        if read(SYS .. b .. "/status") == "Discharging" then return true end
    end
    return false
end

local function saver_enabled()
    local c = CUPERTINO_CONF or {}
    return c["power.battery_saver"] ~= "0"
end

CUPERTINO_ON_BATTERY = on_battery()

local function saving() return CUPERTINO_ON_BATTERY and saver_enabled() end

-- Chế độ cần đặt cho màn hình `name`, khi người dùng chọn `mode` (nil = mặc định của màn hình).
function cupertino_power_mode(name, mode)
    local builtin = name ~= nil and (name:match("^eDP") or name:match("^LVDS") or name:match("^DSI"))
    if not saving() or not builtin then return mode end
    local mon
    for _, m in ipairs(hl.get_monitors() or {}) do if m.name == name then mon = m end end
    if mon == nil or mon.available_modes == nil then return mode end
    local w, h, r = string.match(mode or "", "^(%d+)x(%d+)@([%d.]+)$")
    w, h, r = tonumber(w), tonumber(h), tonumber(r)
    if r ~= nil and r <= 61 then return mode end   -- người dùng tự chọn tần số thấp: giữ nguyên
    if w == nil then                                -- "preferred"/"highrr"…: độ phân giải lớn nhất
        for _, md in ipairs(mon.available_modes) do
            if w == nil or md.width * md.height > w * h then w, h = md.width, md.height end
        end
    end
    local low
    for _, md in ipairs(mon.available_modes) do
        if md.width == w and md.height == h and md.refresh_rate >= 59
                and (low == nil or md.refresh_rate < low) then
            low = md.refresh_rate
        end
    end
    if low == nil or (r ~= nil and low >= r - 1) then return mode end
    return string.format("%dx%d@%.2f", w, h, low)
end

local function apply_effects()
    pcall(hl.config, { decoration = { blur = { passes = saving() and 1 or 2 } } })
end
apply_effects()

local last = saving()
-- cupertino_user_apply() (conf/user.lua) vừa đọc lại system.conf: bật/tắt tuỳ chọn có hiệu lực ngay
-- (màn hình thì user.lua tự áp lại sau lời gọi này)
function cupertino_power_refresh()
    CUPERTINO_ON_BATTERY = on_battery()
    last = saving()
    apply_effects()
end
local function check()
    CUPERTINO_ON_BATTERY = on_battery()
    if saving() == last then return end
    last = saving()
    apply_effects()
    if cupertino_apply_monitors then cupertino_apply_monitors() end
end

-- Chỉ trong phiên thật: `Hyprland --verify-config` (install.sh dùng để kiểm tra) không có vòng lặp sự kiện,
-- tạo timer lặp ở đó làm Hyprland crash (segfault) → trình cài báo nhầm "hyprland.lua lỗi".
-- (install.sh / safe-update.sh chạy verify với `env -u HYPRLAND_INSTANCE_SIGNATURE` để điều kiện này
--  đúng cả khi chạy từ bên trong phiên MacLand.)
if #BATTERIES > 0 and os.getenv("HYPRLAND_INSTANCE_SIGNATURE") then
    hl.timer(check, { timeout = 4000, type = "repeat" })
    -- lần đọc cấu hình đầu tiên lúc đăng nhập chưa có danh sách màn hình → áp lại khi đã có
    local function reapply() if cupertino_apply_monitors then cupertino_apply_monitors() end end
    hl.on("hyprland.start", reapply)
    hl.on("monitor.added", reapply)
end
