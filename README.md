# Cupertino Plasma

**A macOS-inspired desktop for Fedora Linux — on KDE Plasma 6, and as a standalone Hyprland session.**

![Launchpad](docs/screenshots/launchpad.jpg)

> [Tiếng Việt ở bên dưới](#tiếng-việt) · Not affiliated with Apple Inc. — see [CREDITS.md](CREDITS.md).

> **Status:** the **KDE Plasma** flavour is the stable one. The **Hyprland** flavour is
> **beta** — see [Hyprland beta status](#hyprland-beta-status) before installing it.

Cupertino Plasma is a set of configs, scripts and small QML components that turn a
stock Fedora install into a desktop that looks and behaves like macOS. It ships two
independent flavours that you can install side by side and pick at the login screen:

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

```bash
git clone https://github.com/bquangthien25-hub/cupertino-plasma.git
cd cupertino-plasma

./install.sh kde --all            # KDE Plasma: packages (sudo dnf) + themes + configs
./install.sh hyprland --all       # Hyprland session
./install.sh all --all            # both
```

Then log out, choose **Plasma (Wayland)** (or **Hyprland**) at the login screen.
If you ran the installer from another desktop, the KDE look is applied automatically
on your first Plasma login (log: `~/.cache/cupertino-kde-apply.log`) — log out and in once more afterwards.

| Option | Meaning |
|---|---|
| `--all` | `--packages` + `--themes` |
| `--packages` | install system packages with `sudo dnf` (Fedora only) |
| `--themes` | install MacTahoe/WhiteSur themes, icons, cursor, fonts into your home folder |
| `--login-manager` | (kde) switch the login screen to Plasma Login Manager |
| `--no-apply` | (kde) install files only, don't change the current look |
| `--dry-run` | (hyprland) print what would be done |

The installer never needs to run as root, is safe to re-run, and backs up any file it
replaces to `~/.config_backup_cupertino_<time>/`. The repo is linked to
`~/.local/share/cupertino-plasma`, so you can clone it anywhere and update with `git pull`.

Re-apply the KDE look at any time (inside Plasma): `cupertino-kde-apply`
(it rebuilds the top panel, so widgets you added there are removed).

### Uninstall (KDE)

```bash
./kde/uninstall.sh     # back to Breeze Dark with the default Plasma layout
```
Packages and themes are left installed.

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
hai phiên bản độc lập, cài song song và chọn ở màn hình đăng nhập:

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

```bash
git clone https://github.com/bquangthien25-hub/cupertino-plasma.git
cd cupertino-plasma
./install.sh kde --all        # hoặc: hyprland --all, all --all
```

Đăng xuất, chọn phiên **Plasma (Wayland)** ở màn hình đăng nhập. Nếu chạy bộ cài từ
desktop khác (vd. GNOME), giao diện sẽ tự áp dụng ở lần đăng nhập Plasma đầu tiên;
sau đó đăng xuất và đăng nhập lại một lần nữa.

- Không chạy bằng `sudo`; bộ cài tự hỏi mật khẩu khi cần cài gói.
- Chạy lại bao nhiêu lần cũng được; file bị thay đều được sao lưu vào `~/.config_backup_cupertino_<thời gian>/`.
- Áp dụng lại giao diện KDE: `cupertino-kde-apply`. Gỡ phần KDE: `./kde/uninstall.sh`.
- `--login-manager`: đổi màn hình đăng nhập sang Plasma Login Manager (an toàn: không tắt màn hình đăng nhập cũ trước).

Đóng góp (ảnh chụp, hỗ trợ distro khác, bản dịch) rất được hoan nghênh — mở Issue hoặc Pull Request.
