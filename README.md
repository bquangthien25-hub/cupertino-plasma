# Cupertino Plasma

**A macOS-inspired desktop for Fedora Linux — on KDE Plasma 6, and as a standalone Hyprland session.**

![Launchpad](docs/screenshots/launchpad.jpg)

> [Tiếng Việt ở bên dưới](#tiếng-việt) · Not affiliated with Apple Inc. — see [CREDITS.md](CREDITS.md).

> **Status:** the **KDE Plasma** flavour is the stable one. The **Hyprland** flavour is
> **beta** — see [Hyprland beta status](#hyprland-beta-status) before installing it.

Cupertino Plasma is a set of configs, scripts and small QML components that turn a
stock Fedora install into a desktop that looks and behaves like macOS. It ships two
independent flavours. **Install one of them per computer** (they configure the same GTK,
theme and input-method files, so installing both makes them overwrite each other):

| | **KDE Plasma** (`kde/`) — stable | **Hyprland** (`hyprland/`) — beta |
|---|---|---|
| Best for | Everyday use, stability, all KDE apps & settings | Tinkerers, 1:1 gestures, a fully custom shell |
| Menu bar | Plasma panel + global menu + System menu | Quickshell menu bar + Control Center |
| Dock | Crystal Dock with parabolic zoom | Quickshell dock with magnification |
| Launchpad | Quickshell, blurred wallpaper, paged 7×5 grid | Quickshell |
| Window switcher | Cover Switch (tilted windows) | Hyprland cycle |
| Minimize | Magic Lamp (genie) | Hide to Dock |

## Features

**KDE Plasma flavour**
- MacTahoe Dark global theme, WhiteSur icons, macOS cursor, Inter font, traffic-light window buttons on the left
- Slim top bar with a **System menu** (About, System Settings, App Store, Force Quit, Sleep, Restart…, Shut Down…, Lock Screen, Log Out…) and the app's global menu
- **Crystal Dock** — floating, translucent, parabolic zoom, intelligent auto-hide
- **Launchpad** — full-screen app grid over the blurred wallpaper, type to search, swipe/scroll through pages
- **Touchpad gestures** (KWin script): 3 fingers ←/→ switch desktop · ↑ Mission Control (Overview) · ↓ App Exposé · 4-finger pinch in Launchpad · pinch out Show Desktop
- **Alt+Tab / Meta+Tab**: Cover Switch; **Meta+\`**: windows of the current app
- **Magic Lamp** minimize, 4 virtual desktops, natural scrolling, two-finger right click
- Vietnamese input: **IBus Unikey** (Super+Space to switch)
- Optional **Plasma Login Manager** (done safely — the old login manager is never disabled first)

**Hyprland flavour (beta)** — menu bar, Control Center (Wi-Fi, Bluetooth, VPN, power profiles,
brightness, volume), dock, Spotlight (`⌘ Space`: apps, maths, `>` shell commands), Launchpad,
Mission Control, **Notification Center** (click the clock: grouped notifications, Focus mode,
widgets), **desktop widgets** (clock, calendar, weather, batteries), a **`⌘ Tab` app switcher**,
**volume/brightness HUD**, notification banners, macOS lock screen (hyprlock), `⌘` key layer
(`⌘C/⌘V` in apps, still `Ctrl+C` = SIGINT in terminals), 1:1 three/four-finger gestures,
traffic-light title bars (hyprbars), Fcitx5 Unikey. Fully independent of GNOME settings.
See [hyprland/README.md](hyprland/README.md) for the shortcut table.

## Requirements

- **Fedora 44/45** (the installer uses `dnf`; Plasma 6.8 and Quickshell 0.2 are in the official repos).
  Other distros: the configs work, but install the packages yourself (list below).
- KDE flavour: KDE Plasma **6.x** on **Wayland**.
- Hyprland flavour: Hyprland **0.57+** (Lua config) from COPR `sdegler/hyprland`.

## Install

**1. Choose one edition.** Not sure? Pick **KDE Plasma** — it is the stable one.

| Choose… | if you want |
|---|---|
| **KDE Plasma** (stable) | a reliable everyday desktop that looks like macOS, with all KDE apps and settings |
| **Hyprland** (beta) | the closest macOS experience: app menus in the menu bar, Control Center, its own System Settings, macOS-style app install/removal, 1:1 gestures |

**2. Install it — the way you prefer.** Both ways run the same installer and give the same result.

#### Way A — with windows (no terminal)

1. On GitHub click **Code → Download ZIP**, then extract it (double-click the zip).
2. Open the extracted folder and start the setup:
   - **KDE (Dolphin):** double-click **Cupertino Plasma Setup** → *Continue* when asked to trust it.
   - **GNOME (Files):** right-click `setup.sh` → **Run as a Program**. A console flashes up, the setup
     opens in its own window, and you can close the console. (Not in the menu? Press **Ctrl+.** in the
     folder to open a console there, type `./setup.sh`, press Enter.)

   Keep the folder after installing — your desktop uses it directly. Best put it in your home folder
   (e.g. `~/cupertino-plasma`), not Downloads; the setup warns you if it is in Downloads.
3. Pick the edition, tick what to install (keep everything ticked the first time), click **Install**
   and type your password when asked. A progress window shows each step; a log is kept in
   `~/.local/state/cupertino-plasma/`.

Later, open **Cupertino Plasma** from Launchpad / the app menu (Hyprland: also *System Settings →
About → Update, Switch Edition or Remove…*) to **update**, **reinstall**, **switch edition** or
**remove** it — all with windows. (*Update* appears when you installed with `git clone`; with the ZIP,
download the new ZIP, extract it over the same folder, then choose *Reinstall*.)

#### Way B — command line (developers, IT, sysadmins)

Run as your normal user — never with `sudo`; it asks for your password when it needs packages:

```bash
git clone https://github.com/bquangthien25-hub/cupertino-plasma.git
cd cupertino-plasma
./install.sh                      # asks which edition, then installs it
./install.sh kde --all            # or name it: KDE Plasma, packages (sudo dnf) + themes + configs
./install.sh hyprland --all       # Hyprland: packages + themes + macOS-like app set
```

| Command | What it does |
|---|---|
| `./install.sh status` | installed edition, repo path, version (`status --short` prints just `kde` / `hyprland` / `none`) |
| `./install.sh update` | `git pull --ff-only`, then reinstall the current edition (packages untouched) |
| `./install.sh <edition> --switch` | remove the edition you have, then install the other one |
| `./install.sh uninstall [--purge]` | remove whichever edition is installed |

| Option | Meaning |
|---|---|
| `--all` | `--packages` + `--themes` (+ `--apps` for Hyprland) |
| `--packages` | install system packages with `sudo dnf` (Fedora only) |
| `--themes` | install MacTahoe/WhiteSur themes, icons, cursor, fonts into your home folder |
| `--apps` | (hyprland) install the macOS-like app set (App Store, Mail, Maps, ONLYOFFICE…) |
| `--login-manager` | (kde) switch the login screen to Plasma Login Manager |
| `--no-apply` | (kde) install files only, don't change the current look |
| `--dry-run` | (hyprland) print what would be done |
| `--switch` | remove the other edition first, then install this one |
| `-y`, `--yes` | never ask for confirmation (scripts, provisioning) |

Unattended example: `./install.sh hyprland --all -y`. Environment knobs: `CUPERTINO_KEEP_LIBREOFFICE=1`
(don't replace LibreOffice with ONLYOFFICE), `CUPERTINO_MS_FONTS=0` (skip the Microsoft core fonts).

**3. Log out** and pick the session at the login screen: **Plasma (Wayland)** for KDE, or
**Hyprland** for Hyprland (not "Hyprland (uwsm)").
If you ran the KDE installer from another desktop, the KDE look is applied automatically
on your first Plasma login (log: `~/.cache/cupertino-kde-apply.log`) — log out and in once more afterwards.

**One edition per computer.** Both editions write the same GTK, theme and input-method settings,
so the installer refuses to put a second edition on top of the first — switch instead
(Way A: *Switch to…*; Way B: `--switch`).

The installer is safe to re-run and backs up any file it replaces to
`~/.config_backup_<time>/`. The repo is linked to `~/.local/share/cupertino-plasma`, so you
can clone it anywhere.

Re-apply the KDE look at any time (inside Plasma): `cupertino-kde-apply`
(it rebuilds the top panel, so widgets you added there are removed).

### Uninstall

- **With windows:** open **Cupertino Plasma** from Launchpad / the app menu → **Remove**.
- **Command line:**

```bash
./install.sh uninstall            # removes whichever edition is installed
./install.sh uninstall --purge    # Hyprland: also delete your shell preferences
./hyprland/uninstall.sh --dry-run # preview what the Hyprland uninstaller would do
./kde/uninstall.sh                # KDE: back to Breeze Dark with the default Plasma layout
```
Packages, themes and installed apps are left in place.

### Packages (for other distros)

KDE: `plasma-workspace` (Plasma 6), `kvantum`, `crystal-dock`, `quickshell`, `qt6-qttools` (qdbus),
`inter` font, `ibus` + `ibus-unikey`, `git`, `curl`, `sassc`.
Hyprland: see [hyprland/packages.txt](hyprland/packages.txt).

## Customize

| What | Where |
|---|---|
| Dock apps, size, colours | right-click the dock → Settings, or `~/.config/crystal-dock/KDE/*.conf` |
| Launchpad / System menu | `kde/quickshell/shell.qml` (reloads live on save) |
| Gestures | `kde/kwin/cupertino-gestures/contents/ui/main.qml` |
| Window switcher style | System Settings → Window Management → Task Switcher |
| Everything the KDE look sets | `kde/bin/cupertino-kde-apply` |

## Known limitations

- The minimize animation aims at the centre of the dock, not the app's icon (Crystal Dock does not report icon positions to KWin).
- The 3-finger gestures in KDE trigger on release; they don't follow your fingers 1:1 (the built-in 4-finger ones do).
- Crystal Dock is started with `QT_STYLE_OVERRIDE=Breeze`, otherwise Kvantum paints a frosted box over the whole dock window.

## Hyprland beta status

Used daily on one machine (Fedora 45, Hyprland 0.57.2), not yet tested on a clean install.

- **Works in a real session:** menu bar, Spotlight, `⌘` key layer, screenshots, portals
  (file dialogs, theming), Settings, dock auto-hide, hyprbars traffic lights, lock screen.
- **Verified from a fresh install of this repo** (a nested Hyprland session in a clean
  home folder): menu bar, dock icon magnification and tooltips, Launchpad, Control Center,
  Apple menu, Spotlight (apps and maths), notification banners, and the
  `~/.local/share/cupertino-plasma` path layout.
- **Not verified yet:** polkit prompts (power profiles, charge limit), and releasing `⌘`
  to confirm the `⌘ Tab` switcher on real hardware (the switcher itself is tested; it
  also confirms by itself after 8 s without input).
- **Adapts to your hardware:** the charge-limit tile supports Lenovo conservation mode and
  the kernel's standard `charge_control_end_threshold` (ThinkPad, ASUS, Dell, Framework…),
  and is hidden elsewhere. The dGPU indicator only appears on machines with an NVIDIA driver.
  On narrow screens the dock scales itself down to fit.
- **Weather:** the weather widget asks wttr.in (location guessed from your IP). Set
  `CUPERTINO_WEATHER=<city>` to pick a city, or `CUPERTINO_WEATHER=off` to make no
  network request at all. `CUPERTINO_DESKTOP_WIDGETS=0` hides the desktop widgets.
- **Language:** the shell follows `LANG` (Vietnamese for `vi_*`, otherwise English). To
  force one, put `CUPERTINO_LANG=vi` (or `en`) in `~/.config/cupertino-plasma/hyprland.env`.
- **System Settings:** a macOS-style Settings app written in Quickshell (Wi-Fi, Bluetooth,
  Battery, Sound, Appearance (Light / Dark / Auto), Displays, Wallpaper, Desktop & Dock,
  Notifications, Focus, Lock Screen, Keyboard, General, About). Wi-Fi networks have an ⓘ
  details sheet (TCP/IP, DNS, proxy, hardware) like macOS. Wired network, Users, Trackpad and Printers still open GNOME
  Settings. The Wi-Fi, Bluetooth and battery icons in the menu bar open their own menus.
- **Apps:** `./install.sh hyprland --apps` installs a macOS-like app set (App Store via GNOME
  Software + Flathub, Mail, Maps, Photos, Calendar, Contacts, ONLYOFFICE…) and Office fonts
  (metric-compatible free fonts + Microsoft Core Fonts; other commercial fonts are not
  shipped, but `hyprland/scripts/install-fonts.sh <folder>` copies fonts you own).
- **Installing and removing apps the macOS way:** `.rpm`/`.flatpakref` files open in App Store;
  opening an `.AppImage` offers *Move to Applications* (`~/Applications`, shown in Launchpad and
  Spotlight); in Launchpad, press and hold an icon until icons jiggle, then click ✕ to delete
  a Flatpak, AppImage or RPM app (asks for your password; never removes packages other
  software needs; core apps cannot be deleted).
- **Menu bar app menus:** [App] · File · Edit · View · Window · Help on the left of the menu bar,
  sending the matching shortcut to the active window (Linux apps on Wayland do not export a
  global menu, so these are the standard macOS menus).
- **Traffic lights everywhere:** hyprbars for apps without their own buttons, and a small
  plugin (`hyprland/plugins/cupertino-minimize`) that makes the yellow button work in
  GTK4/libadwaita apps.
- **Known limitations:** menus are the standard set, not each app's own menu; GTK3/Qt apps that
  are already open switch Light/Dark the next time they open; hyprbars must be rebuilt after every Hyprland upgrade
  (`hyprland/scripts/build-hyprbars.sh`); packages come from COPR `sdegler/hyprland`.

Reports from Hyprland users are very welcome — please open an issue with your Fedora and
Hyprland versions and `hyprctl configerrors` output.

## Contributing

Issues and pull requests are welcome — especially screenshots, support for other
distros (Arch, openSUSE), and translations. Please test on a fresh user account when you
change an installer.

## License

[GPL-3.0-or-later](LICENSE). Third-party themes, fonts and programs keep their own
licenses — see [CREDITS.md](CREDITS.md).

---

## Tiếng Việt

**Cupertino Plasma** biến Fedora thành một desktop có giao diện và thao tác giống macOS, với
hai phiên bản độc lập. **Mỗi máy chỉ cài MỘT bản** (hai bản cùng ghi cấu hình GTK, theme,
bộ gõ… nên cài cả hai sẽ ghi đè lẫn nhau):

- **KDE Plasma** (`kde/`): theme MacTahoe, dock Crystal Dock phóng to icon, Launchpad
  nền mờ, System menu ở logo góc trên trái, cử chỉ touchpad 3–4 ngón, Alt+Tab kiểu
  Cover Switch, thu nhỏ cửa sổ kiểu "thần đèn", gõ tiếng Việt bằng IBus Unikey (Super+Space).
- **Hyprland** (`hyprland/`) — **bản thử nghiệm (beta)**: shell Quickshell tự viết (menu bar,
  Control Center, dock, Spotlight, Launchpad, Mission Control), phím ⌘, cử chỉ bám tay 1:1,
  Fcitx5 Unikey. Đã chạy thử bản cài mới từ repo (menu bar, dock phóng to icon, Launchpad,
  Control Center, Spotlight, thông báo); còn hộp thoại quyền (polkit) chưa kiểm chứng.
  Giao diện theo `LANG`; muốn ép tiếng Việt: ghi `CUPERTINO_LANG=vi` vào
  `~/.config/cupertino-plasma/hyprland.env`. Có System Settings kiểu macOS riêng, bộ app
  như macOS (App Store, Mail, Maps, ONLYOFFICE… qua `--apps`), chế độ Sáng/Tối/Tự động,
  menu ứng dụng trên Menu Bar, cài AppImage kiểu "Chuyển vào Ứng dụng" và gỡ app bằng cách
  giữ icon trong Launchpad rồi bấm ✕, và nút 🟡 thu nhỏ chạy được cả với app GTK4. Xem mục *Hyprland beta status* ở trên.

Bản **KDE Plasma** là bản ổn định, nên dùng nếu bạn mới bắt đầu.

### Cài đặt

**Bước 1 — Chọn một bản.** Chưa chắc thì chọn **KDE Plasma** (bản ổn định).

| Chọn | nếu bạn muốn |
|---|---|
| **KDE Plasma** (ổn định) | desktop dùng hằng ngày, chắc chắn, giao diện giống macOS, giữ đủ app và cài đặt của KDE |
| **Hyprland** (beta) | giống macOS nhất: menu ứng dụng trên Menu Bar, Control Center, Cài đặt hệ thống riêng, cài/gỡ app kiểu macOS, cử chỉ bám tay 1:1 |

**Bước 2 — Cài theo cách bạn thích.** Hai cách chạy cùng một bộ cài, kết quả như nhau.

#### Cách A — bằng giao diện (không cần gõ lệnh)

1. Trên GitHub bấm **Code → Download ZIP**, rồi giải nén (nhấp đúp file zip).
2. Mở thư mục vừa giải nén và chạy trình cài đặt:
   - **KDE (Dolphin):** nhấp đúp **Cài đặt Cupertino Plasma** → bấm *Tiếp tục* khi được hỏi có tin cậy không.
   - **GNOME (Tệp/Files):** chuột phải `setup.sh` → **Chạy như một chương trình** (Run as a Program).
     Một cửa sổ dòng lệnh hiện thoáng qua, trình cài mở ra cửa sổ riêng, bạn đóng cửa sổ dòng lệnh được
     luôn. (Không thấy mục đó? Trong thư mục bấm **Ctrl+.** để mở dòng lệnh tại đó, gõ `./setup.sh`, Enter.)

   Cài xong thì **giữ thư mục này** — máy dùng thẳng nó. Nên để ở thư mục nhà (vd. `~/cupertino-plasma`),
   đừng để trong Tải về; trình cài sẽ nhắc nếu thư mục đang ở Tải về.
3. Chọn bản, đánh dấu những thứ cần cài (lần đầu: để nguyên tất cả), bấm **Cài đặt** và nhập mật khẩu
   khi được hỏi. Cửa sổ tiến trình hiện từng bước; nhật ký lưu ở `~/.local/state/cupertino-plasma/`.

Về sau, mở **Cupertino Plasma** trong Launchpad / menu ứng dụng (bản Hyprland: còn có ở *Cài đặt hệ
thống → Giới thiệu → Cập nhật, đổi bản hoặc gỡ…*) để **cập nhật**, **cài lại**, **đổi bản** hoặc **gỡ** —
tất cả bằng cửa sổ. (Mục *Cập nhật* có khi bạn tải bằng `git clone`; tải bằng ZIP thì tải ZIP mới,
giải nén đè lên đúng thư mục cũ, rồi chọn *Cài lại*.)

#### Cách B — bằng dòng lệnh (dev, IT, quản trị hệ thống)

Chạy bằng tài khoản thường (**không** dùng `sudo`; bộ cài tự hỏi mật khẩu khi cần cài gói):

```bash
git clone https://github.com/bquangthien25-hub/cupertino-plasma.git
cd cupertino-plasma
./install.sh                  # hỏi bạn chọn bản nào rồi cài
./install.sh kde --all        # hoặc ghi thẳng: bản KDE Plasma
./install.sh hyprland --all   # bản Hyprland (kèm bộ app như macOS)
```

| Lệnh | Làm gì |
|---|---|
| `./install.sh status` | bản đang cài, đường dẫn repo, phiên bản (`status --short` chỉ in `kde` / `hyprland` / `none`) |
| `./install.sh update` | `git pull --ff-only` rồi cài lại bản đang dùng (không đụng gói hệ thống) |
| `./install.sh <bản> --switch` | gỡ bản đang có rồi cài bản kia |
| `./install.sh uninstall [--purge]` | gỡ bản đang cài (`--purge`: xoá cả tuỳ chọn, bản Hyprland) |

Tuỳ chọn: `--all`, `--packages`, `--themes`, `--apps`, `--login-manager`, `--no-apply`, `--dry-run`,
`--switch`, `-y`/`--yes` (không hỏi lại — dùng cho script, cài hàng loạt). Xem đủ: `./install.sh --help`.
Cài không cần tương tác: `./install.sh hyprland --all -y`. Biến môi trường: `CUPERTINO_KEEP_LIBREOFFICE=1`
(giữ LibreOffice), `CUPERTINO_MS_FONTS=0` (bỏ qua font Microsoft).

**Bước 3 — Đăng xuất**, ở màn hình đăng nhập chọn phiên **Plasma (Wayland)** (bản KDE) hoặc
**Hyprland** (bản Hyprland, không chọn "Hyprland (uwsm)"). Nếu chạy bộ cài KDE từ desktop
khác (vd. GNOME), giao diện tự áp dụng ở lần đăng nhập Plasma đầu tiên; sau đó đăng xuất
và đăng nhập lại một lần nữa.

**Mỗi máy chỉ một bản.** Hai bản cùng ghi cấu hình GTK, theme, bộ gõ… nên bộ cài **không cho** cài chồng
bản thứ hai lên bản thứ nhất — hãy đổi bản (Cách A: *Đổi sang bản…*; Cách B: `--switch`).

**Gỡ:** Cách A — mở **Cupertino Plasma** → **Gỡ**. Cách B — `./install.sh uninstall` (`--purge` để xoá
cả tuỳ chọn; xem trước bằng `./hyprland/uninstall.sh --dry-run`). Gói, theme và app đã cài được giữ lại.

- Chạy lại bao nhiêu lần cũng được; file bị thay đều được sao lưu vào `~/.config_backup_<thời gian>/`.
- Áp dụng lại giao diện KDE: `cupertino-kde-apply`.
- `--login-manager` (KDE): đổi màn hình đăng nhập sang Plasma Login Manager (an toàn: không tắt màn hình đăng nhập cũ trước).

Đóng góp (ảnh chụp, hỗ trợ distro khác, bản dịch) rất được hoan nghênh — mở Issue hoặc Pull Request.
