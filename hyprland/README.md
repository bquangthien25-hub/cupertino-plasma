# Cupertino Plasma — phiên Hyprland (Fedora) · beta

> **Bản thử nghiệm.** Xem danh sách đã/chưa kiểm chứng và giới hạn đã biết trong
> [README chính](../README.md#hyprland-beta-status).

Desktop Wayland mang trải nghiệm macOS Sonoma/Sequoia: Menu Bar, Dock nổi,
Control Center, Spotlight, Mission Control, phím `Command`, vuốt 3 ngón 1:1.
Chạy song song với GNOME: GNOME không bị thay đổi.

> Thử nghiệm trên Fedora 45 · Hyprland **0.57** (cấu hình **Lua**) · Quickshell **0.2.1** ·
> hyprlock 0.9 · hypridle 0.1.8 · kitty 0.48 · fcitx5-unikey.

## Cài đặt

```bash
# từ thư mục gốc của repo:
./install.sh hyprland --all       # gói DNF (sudo) + theme user-level + symlink
./install.sh hyprland             # chỉ symlink (chạy lại bao nhiêu lần cũng được)
./install.sh hyprland --dry-run   # xem trước, không thay đổi gì
```

Cấu hình cũ bị thay được chuyển vào `~/.config_backup_<thời gian>/`.
Sau đó đăng xuất và chọn session **"Hyprland"** ở màn hình đăng nhập
(không chọn "Hyprland (uwsm)").

| Nguồn trong `hyprland/` | Liên kết tới |
|---|---|
| `hypr/` | `~/.config/hypr` |
| `quickshell/` | `~/.config/quickshell` |
| `kitty/` | `~/.config/kitty` |
| `fuzzel/` | `~/.config/fuzzel` |
| `fcitx5/` | `~/.config/fcitx5` |
| `autostart/org.fcitx.Fcitx5.desktop` | `~/.config/autostart/` (ẩn fcitx5 trong GNOME) |
| `applications/com.microsoft.VSCode.desktop` | `~/.local/share/applications/` (thêm cờ IME Wayland để gõ tiếng Việt trong VS Code) |
| `environment.d/envvars.conf` | **không liên kết**. `hypr/conf/env.lua` đọc file này, nên biến chỉ áp dụng cho Hyprland |

## Kiến trúc

```text
 GDM ──► session "Hyprland"            (GNOME vẫn nguyên vẹn, chọn được ở GDM)
          │
          ▼
 ┌──────────────────────── Hyprland 0.57 (hypr/hyprland.lua) ────────────────────────┐
 │ conf/env.lua ◄── environment.d/envvars.conf  (fcitx5, Wayland, cursor, GTK theme) │
 │ conf/look + animations   bo góc 12 · blur 2 passes · bezier macOS                 │
 │ conf/input               Alt⇄Super · touchpad · vuốt 3 ngón                       │
 │ conf/keybinds + mackeys  Cmd+… → Ctrl+… (terminal: Ctrl+Shift+…)                  │
 │ conf/rules               fcitx5 · VirtualBox→Space 4 · Burp/Ghidra/Wireshark→3    │
 │ conf/plugins             hyprbars: 🔴🟡🟢 bên trái                                │
 │ conf/autostart ─┬─► quickshell ─► shell.qml                                       │
 │                 │     ├─ TopMenuBar ── ControlCenter (Wi-Fi/BT/VPN/tuned/80%)     │
 │                 │     ├─ FloatingDock (ghim · đang chạy · Downloads/ẩn/Thùng rác) │
 │                 │     ├─ SpotlightModal · Launchpad · MissionControl              │
 │                 │     ├─ AppSwitcher (⌘Tab) · OSD (HUD âm lượng/độ sáng)          │
 │                 │     ├─ DesktopWidgets (đồng hồ · lịch · thời tiết · pin)        │
 │                 │     └─ NotificationPopup + NotificationCenter (services/Notifs) │
 │                 │        services/: SysInfo ◄── scripts/qs-status.sh (5s)         │
 │                 ├─► hyprpaper  (hình nền, hypr/wallpaper.conf)                    │
 │                 ├─► hypridle ──► hyprlock (màn hình khoá Sonoma)                  │
 │                 ├─► fcitx5 -d (Unikey) · hyprpolkitagent · cliphist               │
 └─────────────────┴─────────────────────────────────────────────────────────────────┘
   kitty (Wayland native trong Hyprland, XWayland trong GNOME) · fuzzel (dự phòng Spotlight)
   scripts/: spotlight · mission-control · macos-screenshot · gpu-status ·
             toggle-conservation · vpn-toggle · clipboard-history · set-wallpaper
```

## Phím tắt

Phím **Alt trái** (sát Space) đóng vai trò **⌘ Command**, phím **Win** là
**⌥ Option** (`kb_options = altwin:swap_lalt_lwin`).

### Hệ thống & cửa sổ

| Phím | Tác dụng |
|---|---|
| `⌘ Space` | Spotlight (tìm app · tính toán · `>` lệnh shell) |
| `⌘ Return` | Terminal (kitty) |
| `⌘ Tab` / `⌘ ⇧ Tab` | Chuyển ứng dụng (giữ ⌘ để chọn trong dải icon, nhả ⌘ để chuyển; `⌘ Q` thoát app đang chọn, `⌘ Esc` huỷ) |
| `⌥ Tab` | Xoay vòng từng cửa sổ |
| `⌘ Q` | Thoát ứng dụng |
| Bấm **đồng hồ** trên Menu Bar | Notification Center (thông báo + widget, nút Tập trung) |
| Phím âm lượng / độ sáng | Đổi mức kèm HUD giữa màn hình như macOS |
| `⌘ ⌥ Esc` | Force Quit |
| `⌘ H` | Ẩn cửa sổ xuống Dock |
| `⌘ M` | Phóng to / trả lại |
| `⌘ Ctrl F` | Toàn màn hình |
| `⌘ Shift F` | Thả nổi / xếp lát |
| `⌘ + kéo chuột trái / phải` | Di chuyển / đổi kích thước cửa sổ |
| `⌘ Shift V` | Lịch sử clipboard |
| `⌘ Ctrl Q` | Khoá màn hình |
| `⌘ Shift Q` | Đăng xuất |
| `⌘ Shift R` | Nạp lại Hyprland |

### Spaces & Mission Control

| Phím / cử chỉ | Tác dụng |
|---|---|
| Vuốt **3 hoặc 4 ngón trái/phải** · `Ctrl ←/→` | Chuyển Space (bám tay 1:1) |
| Vuốt **3 hoặc 4 ngón lên** · `Ctrl ↑` | Mission Control |
| Vuốt **3 hoặc 4 ngón xuống** · `Ctrl ↓` | Cửa sổ đã ẩn (App Exposé) |
| **Chụm 4 ngón** (ngón cái + 3 ngón) | Launchpad |
| `⌘ 1..9` · `Ctrl 1..9` | Tới Space 1..9 |
| `⌘ Shift 1..9` | Chuyển cửa sổ sang Space 1..9 |

### Chụp màn hình (`~/Pictures/Screenshots` + clipboard)

| Phím | Tác dụng |
|---|---|
| `⌘ Shift 3` · `Print` | Toàn màn hình |
| `⌘ Shift 4` | Vùng chọn bằng chuột |
| `⌘ Shift 5` | Vùng chọn + chú thích (satty) |

### Soạn thảo (lớp `Command`, `hypr/conf/mackeys.lua`)

| Phím | Ứng dụng GUI | Terminal (kitty, foot, Alacritty…) |
|---|---|---|
| `⌘ C / V` | Ctrl C / V | Ctrl Shift C / V (copy/paste) |
| `⌘ X Z A S R P O B I U K D E G L Y` | Ctrl + phím đó | bỏ qua |
| `⌘ T / W / N / F` | Ctrl T / W / N / F | tab mới / đóng tab / cửa sổ mới / tìm scrollback |
| `⌘ Shift Z` · `⌘ Shift T` | Redo · mở lại tab | bỏ qua |
| `⌘ ← / →` · `⌘ ↑ / ↓` | Đầu/cuối dòng · đầu/cuối tài liệu | như GUI |
| `⌘ Backspace` | Xoá về đầu dòng | Ctrl U |
| `Ctrl C` | Ctrl C | **SIGINT** (giữ nguyên) |
| `Ctrl Space` | Bật/tắt tiếng Việt (fcitx5) | như GUI |

Phím cứng của laptop: âm lượng, mic, độ sáng, media hoạt động cả khi đang khoá màn hình.

### Idle (hypridle)

3 phút giảm sáng → 5 phút khoá → 7 phút tắt màn hình → 15 phút ngủ (chỉ khi
dùng pin). Video đang phát sẽ chặn idle.

## Tuỳ biến nhanh

| Muốn đổi | Sửa ở đâu |
|---|---|
| Hình nền (Desktop + màn hình khoá) | `scripts/set-wallpaper.sh <ảnh>` |
| Avatar màn hình khoá | thay file `~/.face` |
| App ghim trên Dock | `pinnedSpec` đầu `quickshell/components/FloatingDock.qml` |
| Màu / bo góc / font của shell | `quickshell/Theme.qml` |
| Phím tắt | `hypr/conf/keybinds.lua`, `hypr/conf/mackeys.lua` |
| Window rules | `hypr/conf/rules.lua` |
| Biến môi trường (chỉ Hyprland) | `environment.d/envvars.conf` |

## Debug nhanh

```bash
# Hyprland
Hyprland --verify-config -c ~/.config/hypr/hyprland.lua   # kiểm tra cú pháp (ngoài session)
hyprctl configerrors                                       # lỗi khi đang chạy
hyprctl reload                                             # hoặc ⌘ Shift R

# Quickshell (Menu Bar, Dock, Spotlight…)
qs log                                       # xem log của instance đang chạy
pkill quickshell; quickshell                 # chạy lại ở foreground để thấy lỗi QML
quickshell ipc call spotlight toggle         # thử IPC: spotlight|launchpad|missioncontrol|controlcenter|applemenu
quickshell ipc call spotlight search firefox # mở Spotlight với truy vấn; 'spotlight top' = kết quả đầu, 'spotlight accept' = Enter

# Bộ gõ tiếng Việt
fcitx5-diagnose | less                       # chẩn đoán toàn bộ
fcitx5-remote -n                             # bộ gõ hiện tại (keyboard-us / unikey)
fcitx5 -rd                                   # khởi động lại fcitx5
env | grep -E 'IM_MODULE|XMODIFIERS'          # biến IM trong terminal của Hyprland

# GPU rời NVIDIA (laptop hybrid, D3cold)
~/.local/share/cupertino-plasma/hyprland/scripts/gpu-status.sh -v          # none | off | idle | on + chi tiết
cat /sys/bus/pci/devices/*/power_state 2>/dev/null | sort | uniq -c
lspci -d 10de: -k                            # card có trên bus PCI / driver nào

# Giới hạn sạc 80% (Lenovo conservation_mode hoặc charge_control_end_threshold)
~/.local/share/cupertino-plasma/hyprland/scripts/toggle-conservation.sh status   # on | off | unsupported

# Màn hình khoá / idle / hình nền
hyprlock                                     # thử ngay (mở khoá bằng mật khẩu)
pkill hypridle; hypridle                     # xem log các listener
pkill hyprpaper; hyprpaper                   # xem log hình nền
```

Nếu hyprlock bị treo và không mở khoá được: chuyển sang TTY (`Ctrl Alt F3`),
đăng nhập rồi chạy `pkill -USR1 hyprlock` (tín hiệu mở khoá của hyprlock).

## Giao diện độc lập với GNOME

Hyprland **không đọc, không ghi** dconf/gsettings của GNOME. Đổi theme hay xoá cấu hình
bên GNOME không ảnh hưởng Hyprland (và ngược lại).

| Lớp | Nguồn cấu hình (trong hyprland/) |
|---|---|
| GSettings của mọi app trong Hyprland | `GSETTINGS_BACKEND=keyfile` → `~/.config/glib-2.0/settings/keyfile`, ghi mỗi lần khởi động bởi `scripts/hypr-appearance.sh` (theme, icon, cursor, font, dark, nút trái) |
| GTK3 / GTK4 | `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini` + `GTK_THEME` (MacTahoe-Dark, dự phòng WhiteSur-Dark) trong `hypr/conf/env.lua` |
| Portal | `xdg-desktop-portal/hyprland-portals.conf` (hyprland: chia sẻ/chụp màn hình; gtk: hộp thoại file, Settings; không dùng backend gnome). `systemd/xdg-desktop-portal-gtk.service.d/` cho portal-gtk đọc keyfile **chỉ khi** phiên là Hyprland |
| Qt | `qt6ct/`, `qt5ct/` (tối, icon WhiteSur, font Inter, nút hộp thoại kiểu Mac). Dùng khi đã cài `qt6ct qt5ct`; chưa cài thì tự dùng cầu nối `gtk3` |
| Phiên | `XDG_CURRENT_DESKTOP=Hyprland` (không giả GNOME). Riêng `scripts/settings.sh` đặt `GNOME` cho **một tiến trình** gnome-control-center để hiện đủ mục Wi-Fi/Bluetooth |

Đổi giao diện Hyprland: sửa biến đầu `scripts/hypr-appearance.sh` (+ hai `settings.ini`),
rồi đăng nhập lại hoặc chạy `scripts/hypr-appearance.sh && systemctl --user restart xdg-desktop-portal-gtk`.

## Ghi chú

* **Thanh tiêu đề 🔴🟡🟢 (hyprbars)**: gói `hyprland-plugins` của COPR thường build cho
  bản Hyprland cũ hơn và báo *Version mismatch*. `scripts/build-hyprbars.sh` tự build
  bản khớp phiên bản (không cần sudo) vào `~/.local/lib/hyprland/`. `install.sh` tự
  chạy script này khi cần; **sau mỗi lần nâng cấp Hyprland hãy chạy lại `./install.sh`**.
* **input-remapper**: không dùng preset `Super→Ctrl` vì Hyprland đã xử lý
  theo từng cửa sổ (xem `input-remapper-2/README.md`).
* **Hyprland 0.57** dùng cấu hình Lua. Tài liệu `hyprland.conf` cũ trên mạng
  không còn áp dụng. Tham chiếu API: `/usr/share/hypr/stubs/hl.meta.lua`.
* Nhật ký triển khai và những chỗ khác với đặc tả: `CLAUDE.md` §4.
