# Cupertino Plasma — phiên Hyprland (Fedora) · beta

> **Bản thử nghiệm.** Xem danh sách đã/chưa kiểm chứng và giới hạn đã biết trong
> [README chính](../README.md#hyprland-beta-status).

Desktop Wayland mang trải nghiệm macOS Sonoma/Sequoia: Menu Bar, Dock nổi,
Control Center, Spotlight, Mission Control, phím `Command`, vuốt 3 ngón 1:1.
Chạy song song với GNOME: GNOME không bị thay đổi.

> Thử nghiệm trên Fedora 45 · Hyprland **0.57** (cấu hình **Lua**) · Quickshell **0.2.1** ·
> hyprlock 0.9 · hypridle 0.1.8 · kitty 0.48 · fcitx5-unikey.

## Cài đặt

**Bằng giao diện:** chạy `setup.sh` ở thư mục gốc repo (KDE: nhấp đúp *Cài đặt Cupertino Plasma*) →
chọn Hyprland → Cài đặt. Sau khi cài: *Cài đặt hệ thống → Giới thiệu → Cập nhật, đổi bản hoặc gỡ…*,
hoặc mở app **Cupertino Plasma** trong Launchpad.

**Bằng dòng lệnh:**

```bash
# từ thư mục gốc của repo:
./install.sh hyprland --all       # gói DNF (sudo) + bộ app + font Office + theme + symlink
./install.sh hyprland --apps      # chỉ bộ app như macOS (App Store, Mail, Maps, ONLYOFFICE…) + font
./install.sh hyprland             # chỉ symlink (chạy lại bao nhiêu lần cũng được)
./install.sh hyprland --dry-run   # xem trước, không thay đổi gì
./install.sh hyprland --switch    # đang dùng bản KDE: gỡ bản KDE rồi cài bản này
./install.sh update               # git pull rồi cài lại
./install.sh uninstall            # gỡ (--purge xoá cả tuỳ chọn; ./hyprland/uninstall.sh --dry-run xem trước)
```

> **Mỗi máy chỉ cài một bản** (KDE *hoặc* Hyprland). Bộ cài từ chối cài bản Hyprland khi máy
> đang có bản KDE, trừ khi dùng `--switch`.

### Bộ ứng dụng (`--apps`)

`scripts/install-apps.sh` cài sẵn các app tương đương app có sẵn của macOS và ghim lên Dock:
App Store (GNOME Software + Flathub), Firefox, Mail (Thunderbird), Maps, Photos (Loupe),
Calendar, Contacts, Notes (Text Editor), Preview (Papers), QuickTime (Showtime), Music
(Decibels), Photo Booth (Snapshot), Calculator, Clock, Weather, Activity Monitor, Disk
Utility và **ONLYOFFICE** thay Pages/Numbers/Keynote. ONLYOFFICE được đặt làm app mặc định
cho `.docx/.xlsx/.pptx`; LibreOffice có sẵn của Fedora được đề nghị gỡ (chỉ giữ một bộ Office).

`scripts/install-fonts.sh [thư mục]` cài font để văn bản Office hiển thị đúng: Carlito/Caladea/
Liberation (cùng kích thước Calibri/Cambria/Arial/Times) và Microsoft Core Fonts (tải theo
giấy phép của Microsoft). Font thương mại khác (bộ font của Office, `C:\Windows\Fonts`…) repo
**không kèm** vì không được phép phát hành lại: nếu bạn có, chỉ cần
`scripts/install-fonts.sh /đường/dẫn/thư-mục-font` (hoặc đặt `CUPERTINO_FONTS_DIR` trước khi chạy
`--apps`).

### Cài & gỡ ứng dụng như macOS

| Việc | Cách làm |
|---|---|
| Cài app từ kho | **App Store** trên Dock (Fedora + Flathub). File `.rpm`, `.flatpakref` tải về cũng mở bằng App Store |
| Cài AppImage | Nhấp đúp file `.AppImage` → **Chuyển vào Ứng dụng** (như kéo app vào Applications): file được chuyển vào `~/Applications`, có icon trong Launchpad/Spotlight. Chọn **Mở** để chạy thử không cài |
| Gỡ app | Launchpad → **giữ chuột** trên một icon → các icon rung → bấm **✕** → **Xoá**. App Flatpak, AppImage và app RPM đều gỡ được; app RPM hỏi mật khẩu quản trị, và không gỡ nếu phần mềm khác cần nó. App lõi (Finder, App Store, Cài đặt, Terminal…) không có ✕. Tài liệu và cài đặt của người dùng được giữ lại |
| Gỡ AppImage trong Finder | Kéo file trong thư mục **Ứng dụng** (thanh bên Finder) vào Thùng rác: mục Launchpad tự biến mất |

Script: `scripts/appimage.sh`, `scripts/uninstall-app.sh`; giao diện: `quickshell/components/InstallDialog.qml`,
`quickshell/components/Launchpad.qml`, `quickshell/services/Installer.qml`.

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
| `⌘ Q` | Thoát ứng dụng (đóng mọi cửa sổ của app, như macOS) |
| Bấm **đồng hồ** trên Menu Bar | Notification Center (thông báo + widget, nút Tập trung) |
| Phím âm lượng / độ sáng | Đổi mức kèm HUD giữa màn hình như macOS |
| `⌘ ⌥ Esc` | Force Quit |
| `⌘ H` · `⌥ ⌘ H` | Ẩn ứng dụng · Ẩn ứng dụng khác |
| `⌘ M` | Thu nhỏ cửa sổ xuống Dock |
| `⌘ Ctrl F` | Toàn màn hình |
| `⌘ ,` | Cài đặt của app đang dùng |
| `⌘ +` · `⌘ −` · `⌘ 0` | Phóng to · thu nhỏ · kích thước thực (nội dung app) |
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
| `Ctrl 1..9` | Tới Space 1..9 (`⌘ 1..9` để lại cho app, ví dụ chuyển tab trình duyệt) |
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
| `⌘ T / W / N / F` | Ctrl T / W / N / F (`⌘ F` = Tìm) | tab mới / đóng tab / cửa sổ mới / tìm scrollback |
| `⌘ 1..9` | Ctrl 1..9 (tab 1..9) | như GUI |
| `⌘ Shift Z` · `⌘ Shift T` | Redo · mở lại tab | bỏ qua |
| `⌘ ← / →` · `⌘ ↑ / ↓` | Đầu/cuối dòng · đầu/cuối tài liệu | như GUI |
| `⌘ Backspace` | Xoá về đầu dòng | Ctrl U |
| `Ctrl C` | Ctrl C | **SIGINT** (giữ nguyên) |
| `Ctrl Space` | Bật/tắt tiếng Việt (fcitx5) | như GUI |

Phím cứng của laptop: âm lượng, mic, độ sáng, media hoạt động cả khi đang khoá màn hình.

### Menu Bar

Bên trái Menu Bar có menu của app đang dùng như macOS: **[Tên app] · Tệp · Sửa · Xem · (Đi) ·
Cửa sổ · Trợ giúp**. App Linux trên Wayland không xuất menu toàn cục, nên đây là bộ menu chuẩn
của macOS: mỗi mục gửi phím tắt tương ứng tới cửa sổ đang dùng (`cupertino_menu()` trong
`hypr/conf/mackeys.lua`). Menu **Cửa sổ** liệt kê các cửa sổ của app; menu **Đi** (khi ở
màn hình nền/Finder) mở nhanh Tài liệu, Tải về, Ứng dụng, Thùng rác…

Một số app có bộ menu riêng với phím tắt thật của app (`cupertino_keys()`, nhận cả hợp âm như
Ctrl+K Ctrl+O): **VS Code / VSCodium / Cursor** (Tệp · Sửa · Vùng chọn · Xem · Đi · Chạy ·
Terminal) và **trình duyệt** Firefox / Chrome / Brave / Edge (Tệp · Sửa · Xem · Lịch sử · Dấu trang).

### Cửa sổ

🟡 / ⌘M thu nhỏ: cửa sổ bay vào ô của nó trên Dock; bấm ô đó để cửa sổ nở ra về đúng chỗ cũ.
🟢 / nhấp đúp thanh tiêu đề: phóng vừa vùng làm việc (chừa Menu Bar và Dock, không toàn màn hình);
bấm lần nữa trả về kích thước & vị trí cũ. Toàn màn hình thật: ⌃⌘F. (`hypr/conf/windowfx.lua`)

### Idle (hypridle)

3 phút giảm sáng → 5 phút khoá → 7 phút tắt màn hình → 15 phút ngủ (chỉ khi
dùng pin). Video đang phát sẽ chặn idle.

## Tuỳ biến nhanh

| Muốn đổi | Sửa ở đâu |
|---|---|
| Hầu hết tuỳ chọn (Wi-Fi, Bluetooth, Pin, Âm thanh, **Giao diện Sáng/Tối/Tự động**, Hình nền, Dock, Widget, Ngôn ngữ…) | **System Settings** (menu  › System Settings…, hoặc `quickshell ipc call settings open <mục>`) |
| Hình nền (Desktop + màn hình khoá) | System Settings › Hình nền, hoặc `scripts/set-wallpaper.sh <ảnh>` → lưu ở `~/.config/cupertino-plasma/wallpaper.conf` |
| Tuỳ chọn shell (ngôn ngữ, thời tiết, widget, phóng to Dock, banner, giao diện, hiện app KDE) | `~/.config/cupertino-plasma/shell.json` (System Settings ghi file này) |
| Avatar màn hình khoá | thay file `~/.face` |
| App ghim trên Dock | `pinnedSpec` đầu `quickshell/components/FloatingDock.qml` |
| Màu / bo góc / font của shell | `quickshell/Theme.qml` |
| Chuột, bàn di chuột, lặp phím, độ phân giải / tần số quét / tỉ lệ màn hình, Night Shift, phím tắt Spotlight/Launchpad/chụp màn hình… | **System Settings** → lưu `~/.config/cupertino-plasma/system.conf`, Hyprland áp dụng ngay (`hypr/conf/user.lua`) |
| Phím tắt khác | `hypr/conf/keybinds.lua`, `hypr/conf/mackeys.lua` |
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
| GSettings của mọi app trong Hyprland | `GSETTINGS_BACKEND=keyfile` → `~/.config/glib-2.0/settings/keyfile`, ghi mỗi lần khởi động bởi `scripts/hypr-appearance.sh` (cursor, font, nút trái) |
| Sáng / Tối | System Settings › Giao diện → `scripts/cupertino-appearance.sh light\|dark`: theme GTK MacTahoe-Light/Dark (dự phòng WhiteSur), icon WhiteSur-light/dark, `color-scheme`, `gtk-4.0/gtk.css` cho libadwaita, bảng màu qt6ct/qt5ct, thanh tiêu đề hyprbars; kitty tự đổi qua `kitty/*-theme.auto.conf` |
| GTK3 / GTK4 | `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini` (sinh bản sao, không symlink, vì chế độ Sáng/Tối ghi vào) + `GTK_THEME` trong `hypr/conf/env.lua` |
| Portal | `xdg-desktop-portal/hyprland-portals.conf` (hyprland: chia sẻ/chụp màn hình; gtk: hộp thoại file, Settings; không dùng backend gnome). `systemd/xdg-desktop-portal-gtk.service.d/` cho portal-gtk đọc keyfile **chỉ khi** phiên là Hyprland |
| Qt | `qt6ct/`, `qt5ct/` (bảng màu `macOS-Light`/`macOS-Dark`, icon WhiteSur, font Inter, nút hộp thoại kiểu Mac). Dùng khi đã cài `qt6ct qt5ct`; chưa cài thì tự dùng cầu nối `gtk3` |
| Phiên | `XDG_CURRENT_DESKTOP=Hyprland` (không giả GNOME). Cài đặt hệ thống là app riêng (Quickshell): Wi-Fi, Bluetooth, Mạng, Âm thanh, Màn hình, Bàn phím, Chuột, Máy in… — không cần gnome-control-center hay KDE |

Đổi Sáng/Tối: System Settings › Giao diện (shell đổi ngay; app GTK 4, Firefox, kitty đổi ngay;
app GTK 3 / Qt đang mở đổi ở lần mở sau). Đổi font, cursor: sửa biến đầu `scripts/hypr-appearance.sh`,
rồi đăng nhập lại hoặc chạy `scripts/hypr-appearance.sh && systemctl --user restart xdg-desktop-portal-gtk`.

## Ghi chú

* **Thanh tiêu đề 🔴🟡🟢 (hyprbars)**: gói `hyprland-plugins` của COPR thường build cho
  bản Hyprland cũ hơn và báo *Version mismatch*. `scripts/build-hyprbars.sh` tự build
  bản khớp phiên bản (không cần sudo) vào `~/.local/lib/hyprland/`. `install.sh` tự
  chạy script này khi cần; **sau mỗi lần nâng cấp Hyprland hãy chạy lại `./install.sh`**.
* **Mọi cửa sổ đều có 🔴🟡🟢**:
  * App tự vẽ thanh tiêu đề (GTK3/4, libadwaita, Chrome, Electron…) dùng nút của theme
    MacTahoe. App xin compositor vẽ viền (kitty, app Qt, VS Code…) nhận thanh hyprbars.
    Plugin nhỏ `plugins/cupertino-minimize` (build cùng `scripts/build-hyprbars.sh`) tự
    phân biệt hai loại theo giao thức xdg-decoration, nên không bao giờ có 2 bộ nút
    và không cần danh sách app.
  * Plugin này cũng bật nút 🟡 cho app GTK4 (Hyprland không báo khả năng "thu nhỏ", nên
    GTK4 vẽ nút vàng mờ): bấm 🟡 thu nhỏ cửa sổ xuống Dock như macOS.
  * Firefox: `scripts/firefox-macos.sh` (chạy mỗi lần đăng nhập) thay nút − ▢ × bằng
    🔴🟡🟢 qua `userChrome.css` của từng profile.
  * VS Code/Cursor: `install.sh` đặt `"window.titleBarStyle": "native"`.
  * ONLYOFFICE: `scripts/onlyoffice-macos.sh` (chạy mỗi lần đăng nhập) bật khung cửa sổ hệ
    thống, thay khung − ▢ × tự vẽ (bị viền xám khi chạy qua XWayland).
  * Telegram, Vesktop/Discord tự vẽ nút kiểu riêng: bật *Use system window frame* /
    *native title bar* trong cài đặt của app để có thanh 🔴🟡🟢.
* **System Settings** là app riêng viết bằng Quickshell (`quickshell/settings/`), tự vẽ
  đèn giao thông nên hyprbars bỏ qua lớp `org.quickshell`. Mạng có dây, Người dùng,
  Bàn di chuột, Máy in vẫn mở trang tương ứng của GNOME Settings.
* **App KDE**: máy cài cả phiên KDE Plasma sẽ có nhiều app KDE. Thành phần hệ thống của
  Plasma (System Settings, Discover, Kvantum…) luôn ẩn khỏi Launchpad/Spotlight; app KDE trùng
  chức năng với bộ app kiểu macOS cũng ẩn. Bật lại: System Settings › Màn hình nền & Dock ›
  *Hiện app của KDE Plasma*.
* **Hình nền**: `scripts/ensure-wallpaper.sh` (chạy trước hyprpaper) tự chọn hình nền mặc định
  của Fedora khi chưa có `wallpaper.conf`, để hyprpaper và màn hình khoá không bị lỗi.
* **Giới hạn inotify**: `scripts/install-system-packages.sh` nâng `fs.inotify.max_user_instances`
  lên 1024 (`/etc/sysctl.d/90-cupertino-inotify.conf`); mặc định 128 không đủ khi mở nhiều app
  GTK (lỗi *Unable to find default local file monitor type*).
* **Cảnh báo "started without start-hyprland"**: chỉ xuất hiện khi chạy `Hyprland` trực tiếp.
  Phiên "Hyprland" ở màn hình đăng nhập đã dùng `start-hyprland`.
* **input-remapper**: không dùng preset `Super→Ctrl` vì Hyprland đã xử lý
  theo từng cửa sổ (xem `input-remapper-2/README.md`).
* **Hyprland 0.57** dùng cấu hình Lua. Tài liệu `hyprland.conf` cũ trên mạng
  không còn áp dụng. Tham chiếu API: `/usr/share/hypr/stubs/hl.meta.lua`.
* Nhật ký triển khai và những chỗ khác với đặc tả: `CLAUDE.md` §4.
