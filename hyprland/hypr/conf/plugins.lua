-- hyprbars: thanh tiêu đề với 3 nút Traffic Lights Đỏ–Vàng–Xanh ở góc TRÁI.
-- Gói: hyprland-plugin-hyprbars (COPR sdegler/hyprland) → /usr/lib64/hyprland/.
-- Mọi thứ được bọc điều kiện: nếu plugin thiếu / lệch ABI thì Hyprland vẫn chạy,
-- chỉ hiện thông báo. (Ở chế độ --verify-config plugin không được nạp → bỏ qua.)

-- Ưu tiên bản tự build khớp phiên bản Hyprland (scripts/build-hyprbars.sh →
-- ~/.local/lib/hyprland/), sau đó mới tới bản của gói hệ thống.
local PLUGIN_DIRS = { os.getenv("HOME") .. "/.local/lib/hyprland", "/usr/lib64/hyprland" }

local function notify(msg)
    hl.notification.create({ text = msg, timeout = 10000, color = "rgb(ff5f57)" })
end

local function load_plugin(name)
    for _, dir in ipairs(PLUGIN_DIRS) do
        local path = dir .. "/lib" .. name .. ".so"
        local f = io.open(path, "r")
        if f then
            f:close()
            local ok, err = pcall(hl.plugin.load, path)
            if ok and hl.plugin[name] ~= nil then return true end
            -- Lần đọc config ĐẦU TIÊN khi đăng nhập: load() thành công nhưng plugin chỉ
            -- đăng ký sau khi compositor khởi động xong, rồi Hyprland tự đọc lại config.
            -- Đó không phải lỗi → im lặng, và không thử nạp thêm bản ở thư mục khác.
            if ok then return false end
            -- Hay gặp nhất: "Version mismatch" khi gói plugin build cho bản Hyprland khác.
            notify(name .. ": không nạp được " .. path .. (err and (" — " .. tostring(err)) or "")
                .. ". Chạy ~/.local/share/cupertino-plasma/hyprland/scripts/build-hyprbars.sh")
        end
    end
    return false
end

if load_plugin("hyprbars") and hl.plugin.hyprbars ~= nil then
    hl.config({
        plugin = {
            hyprbars = {
                bar_height                 = 30,
                bar_color                  = "rgba(2a2a2cd9)", -- titlebar macOS dark, hơi trong để blur xuyên qua
                bar_blur                   = true,
                bar_title_enabled          = true,
                bar_text_size              = 11,
                bar_text_font              = "Inter",
                bar_text_weight            = "semibold",
                bar_text_align             = "center",
                bar_buttons_alignment      = "left",
                bar_padding                = 12,
                bar_button_padding         = 8,
                bar_part_of_window         = true,
                bar_precedence_over_border = true,
                icon_on_hover              = true,  -- ký hiệu ×−+ chỉ hiện khi rê chuột, như macOS
                inactive_button_color      = "rgba(5a5a5eff)", -- nút xám khi cửa sổ không focus
                on_double_click            = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
            },
        },
    })

    -- Màu chữ tiêu đề (tên khoá có dấu chấm) — tách riêng để lỗi tên khoá không ảnh hưởng phần trên.
    pcall(hl.config, { plugin = { hyprbars = { ["col.text"] = "rgba(ffffffd9)" } } })

    -- Không vẽ thanh hyprbars cho app TỰ VẼ nút điều khiển (client-side decorations),
    -- nếu không mỗi cửa sổ có 2 bộ nút. Trên Wayland mọi app GTK3/GTK4 (theme WhiteSur
    -- đã có 🔴🟡🟢), Firefox, Chrome/Chromium/Brave, VS Code, Electron, Telegram đều tự vẽ.
    -- hyprbars chỉ còn cho app không có nút: kitty/foot/Alacritty, Qt, Java (Burp, Ghidra),
    -- VirtualBox, Wireshark… Gặp app nào bị 2 bộ nút: thêm class (xem `hyprctl clients`) vào đây.
    local CSD_APPS = table.concat({
        "org\\.gnome\\..*", ".*[Nn]autilus.*", "gnome-.*", "org\\.freedesktop\\..*",
        "firefox.*", "org\\.mozilla\\..*", "google-chrome.*", "chrom(e|ium).*", "brave-browser.*",
        "com\\.microsoft\\.VSCode", "[Cc]ode", "code-oss", "[Cc]ursor", "codium.*",
        "org\\.telegram\\.desktop", ".*[Tt]elegram.*", "discord", "vesktop", "[Ss]lack", "obsidian",
        "[Ss]ignal", "blueman-.*", "nm-connection-editor", "zenity", "com\\.github\\..*",
        "io\\.github\\..*", "app\\.drey\\..*", "de\\.haeckerfelix\\..*", "page\\.tesk\\..*",
        "com\\.mattjakeman\\..*", "xdg-desktop-portal-gtk", "gtk.*", "simple-scan", "evince",
        "eog", "loupe", "baobab", "seahorse", "transmission-gtk", "virt-manager", "satty",
        "com\\.usebottles\\..*", "it\\.mijorus\\..*", "org\\.fedoraproject\\..*",
    }, "|")
    hl.window_rule({ name = "hyprbars-skip-csd", match = { class = "^(" .. CSD_APPS .. ")$" }, ["hyprbars:no_bar"] = true })

    -- Thứ tự thêm nút: Đỏ → Vàng → Xanh (từ trái sang phải với alignment = left).
    hl.plugin.hyprbars.add_button({ -- Đỏ: đóng
        bg_color = "rgb(ff5f57)", fg_color = "rgb(4d0000)", size = 12, icon = "×",
        action   = "hyprctl dispatch 'hl.dsp.window.close()'",
    })
    hl.plugin.hyprbars.add_button({ -- Vàng: thu nhỏ xuống Dock
        bg_color = "rgb(febc2e)", fg_color = "rgb(5a3d00)", size = 12, icon = "−",
        action   = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })']],
    })
    hl.plugin.hyprbars.add_button({ -- Xanh: phóng to
        bg_color = "rgb(28c840)", fg_color = "rgb(003d00)", size = 12, icon = "+",
        action   = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
    })
end
