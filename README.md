# MacLand

**Love how polished macOS feels, but don't want to leave Linux? This desktop is for you.**
MacLand (formerly *Cupertino Plasma*) turns Hyprland on Fedora into a Mac: Dock, Launchpad,
Mission Control, desktop widgets and Liquid Glass, all built to *work* like macOS, not only look like it.

![MacLand desktop: Menu Bar, Dock, widgets and windows with traffic-light buttons](docs/screenshots/windows.jpg)

> 🇬🇧 English · 🇻🇳 [Tiếng Việt](README.vi.md) · Not affiliated with Apple Inc. — see [CREDITS.md](CREDITS.md).

There are plenty of macOS themes for Linux, but most of them stop at *looking* the part. Open an app,
click the yellow button or swipe on the touchpad, and the illusion breaks.

MacLand goes further than a theme. It turns a fresh Fedora install into a desktop that **looks and
behaves** like macOS: a Dock that magnifies under the pointer, Launchpad, Spotlight, Control Center,
touchpad gestures that follow your fingers, traffic-light buttons that work in every app, and its own
System Settings app. It is still entirely your Linux machine.

## Screenshots

| | |
|---|---|
| ![Launchpad](docs/screenshots/launchpad.jpg) | ![Control Center](docs/screenshots/control-center.jpg) |
| **Launchpad** — every app on a blurred backdrop, swipe between pages | **Control Center** — Wi-Fi, Bluetooth, VPN, battery, brightness, volume |
| ![Mission Control](docs/screenshots/mission-control.jpg) | ![Spotlight](docs/screenshots/spotlight.jpg) |
| **Mission Control** — every window and Space at a glance | **Spotlight** — find apps and files, quick maths |
| ![System Settings](docs/screenshots/settings.jpg) | ![Desktop with widgets](docs/screenshots/desktop.jpg) |
| **System Settings**, built from scratch in the macOS style | **Desktop** with clock, calendar, weather and battery widgets |

*Screenshots taken on Fedora 45.*

## Features

**Dock and Launchpad**
- A floating, frosted Dock whose icons magnify under the pointer. One icon per app, with a dot for
  each open window.
- Click an app with several windows to pick one from a list above its icon. Click the app in front
  again to minimise it to the Dock with a genie effect.
- Drop files on an app icon to open them with it, on the Trash to delete them, or on Downloads to
  file them. The Downloads icon is a stack of previews of your newest files, like Stacks.
- A full-screen Launchpad that pages with your fingers. Start typing to search. Hold an icon until
  it jiggles, then click ✕ to uninstall the app.

**Spotlight, Control Center and notifications**
- `Super Space`: find apps, find files by name **and by their contents**, do quick maths, run commands.
  Type `5 km`, `100 usd` or `37 c` to convert units and currencies (Enter copies the result).
- Control Center: Wi-Fi, Bluetooth, VPN, brightness, volume, power mode, Light/Dark.
- A notification center grouped by app, with Focus mode and calendar and weather widgets.

**Desktop, widgets and the Clock app**
- macOS Sonoma-style widgets: Clock, Calendar, Weather, Batteries, Now Playing (with time-synced
  lyrics), Notes (type straight into the widget), Reminders, Photo, Stocks and Alarms.
- Right-click → **Edit Widgets…**: drag to move (snaps to a grid), drag the corner to switch between
  Small, Medium and Large, "−" to remove, and the gallery at the bottom to add more.
- Files in `~/Desktop` appear on the desktop like in Finder: rename in place (F2 or click the name),
  Space for Quick Look, drag files out to other apps or drop them in, and right-click empty space for
  New Folder.
- A **Clock** app: world clock, alarms (repeat on chosen days, 9-minute snooze), a stopwatch with laps,
  and timers.
- **Live wallpapers**: pick a video in Settings → Wallpaper. It pauses while a window is full screen
  or the laptop is in power-saver mode.

**Windows that behave like a Mac's**
- 🔴 🟡 🟢 sit on the left and **really work** in every app: Chrome, Firefox, VS Code, GTK4, Qt and
  Electron apps.
- 🟢 fills the screen without covering the Menu Bar, and the Dock hides itself (move the pointer to the
  bottom edge to show it). Click again to restore the previous size.
- Split the screen with `Super ←` / `Super →`, or Window → Tile Left/Right in the menu bar. Repeat to
  restore the previous size.
- Two-finger swipe to go back and forward in Firefox and Chrome. For other apps, assign "Back /
  Forward" to a three- or four-finger gesture in Settings → Trackpad.
- Mission Control, three-finger swipes between Spaces, and hot corners.
- The Menu Bar hides for full-screen video and apps and comes back when you touch the top edge. You
  can also hide it permanently (Settings → Desktop & Dock → Menu Bar).

**Login screen, startup chime and default apps**
- An optional login screen of its own: blurred wallpaper, a large clock, your user picture,
  Sleep / Restart / Shut Down buttons and a session picker (GNOME and others). It replaces GDM, and
  uninstalling it brings GDM back.
- A short chime when you log in (an original composition; turn it off in Settings → Sound).
- Folders open in Finder, images in the image viewer, PDFs in Papers and text in Text Editor, even after
  installing kitty, GIMP or ONLYOFFICE (which like to take over file types).

**A little Compiz flair** (on by default; turn each one off in Settings → Desktop & Dock → Effects)
- Switching Spaces rotates a 3D cube.
- A Cover Flow Alt+Tab: windows tilted in 3D with reflections (or switch to the macOS icon strip).

**Its own System Settings, no borrowed apps**
- Wi-Fi, Bluetooth, Network & VPN (import WireGuard / OpenVPN files), Battery, Sound, Displays,
  Night Shift, Wallpaper, Dock, Keyboard & shortcuts, Mouse & trackpad, Printers, Users (change your
  picture and password).
- **Storage**: see what fills your disk, empty the Trash and clear caches.
- **Software Update**: apps update right away; system packages download first and install on restart,
  like macOS. The Hyprland stack is held back so that an update can't break the desktop.
- **System Report**, lock-screen timeout, hot corners and more.

**Vietnamese out of the box**
- Vietnamese typing (Unikey) is ready to use. Choose Telex or VNI, spell checking and tone placement
  in Settings.
- The interface is in English or Vietnamese, following the system language or your choice.

**Small things that add up**
- Screenshots: `Print` for the whole screen, `Shift Print` or `Super Shift S` for an area. Shots are
  saved and copied automatically with no window in your way; click the notification to annotate.
- Screen recording: `Super Alt R`, choose a screen and record; press again to stop. A red timer in the
  Menu Bar stops it too. Videos go to Videos/Screen Recordings.
- Clipboard history (`Super V`): search everything you copied, images included, and press Enter to
  paste it into the app.
- Liquid Glass like macOS Tahoe: the Dock, menus, Control Center, Spotlight and more are clearer, with
  edges that catch the light. Prefer the old look? Choose "Frosted" in Settings → Appearance.
- Emoji picker (`Super .`): type "heart", "smile" (or Vietnamese words) and press Enter to insert.
- Quick Look: select a file and press Space to preview images, PDFs, videos and Word/Excel documents.
- Text renders crisply in every app and web page, as on a Mac.
- A macOS-like app set: App Store, Mail, Calendar, Maps, Photos, ONLYOFFICE and more.

## Requirements

- **Fedora 44 or 45.** The installer uses `dnf`. Other distributions can use the configuration, but you
  have to install the packages yourself (see the end of this page).
- Hyprland 0.57 or newer (the installer gets it from the `sdegler/hyprland` COPR).
- Laptops and desktops both work. With several monitors, each one gets its own Menu Bar and Dock.
  Scales of 1×, 1.25× and 2× all work. Keyboard layout and folders (Downloads, Pictures…) follow your
  system settings. Items for a battery, touchpad or brightness control hide themselves when the
  machine has none.
- NVIDIA graphics: install the RPM Fusion driver (`akmod-nvidia`) first. On NVIDIA-only machines the
  configuration turns on the settings Hyprland recommends; on hybrid laptops the Intel/AMD GPU keeps
  driving the screen to save battery.

## Installation

### Option 1 — point and click, no terminal

1. On GitHub, click **Code → Download ZIP** and extract it. Put the folder in your home folder
   (e.g. `~/macland`), not in Downloads.
2. Open the folder and run the installer:
   - **Files (GNOME):** right-click `setup.sh` → **Run as a Program**.
3. Keep the ticked items, click **Install**, and enter your password when asked.
4. **Log out**, and on the login screen pick the **Hyprland** session (not "Hyprland (uwsm)").

**Don't delete the folder** after installing: the desktop runs from it.

### Option 2 — terminal

Run as your normal user, **not** with `sudo`. The installer asks for your password when it needs it.

```bash
git clone https://github.com/bquangthien25-hub/macland.git ~/macland
cd ~/macland
./install.sh --all
```

| Command | What it does |
|---|---|
| `./install.sh status` | Shows whether it is installed, and which version |
| `./install.sh update` | Fetches the latest version and reinstalls (leaves system packages alone) |
| `./install.sh uninstall` | Removes it |

More options: `--packages`, `--themes`, `--apps`, `--login-screen` (the custom login screen),
`--dry-run` and `-y` (don't ask). See them all with `./install.sh --help`.

### Updating and removing

Open **Cupertino Plasma** (MacLand's former name) from Launchpad, or *Settings → About*. From there
you can update, reinstall or remove it, all in a window. Removing it restores your previous
desktop; installed packages, themes and apps are kept.

## FAQ

**Can it break my machine?**
You can run the installer as many times as you like. Every file it replaces is backed up to
`~/.config_backup_<time>/`. Your existing GNOME or KDE session stays available on the login screen.

**Will a Fedora update break the desktop?**
Routine updates leave the Hyprland/Quickshell stack alone. To move to a newer one, run
`cupertino-update hyprland`: it takes a snapshot, upgrades, checks the configuration, and rolls back
automatically if anything fails.

**Do I have to learn Mac shortcuts?**
No. Copy and paste are still `Ctrl C / Ctrl V`; the Super key plays the role of ⌘ for system actions
(Spotlight, Launchpad, Mission Control…). Every shortcut can be changed in Settings → Keyboard.

**I have a Lenovo / ASUS / Dell laptop. Anything special?**
Hardware features switch on when the machine supports them: an 80% charge limit, an NVIDIA
discrete-GPU indicator, and a more compact Dock on small screens.

## Known limitations

To set expectations:

- The Menu Bar shows the standard File · Edit · View… menus, not each app's own menus, because Linux
  apps on Wayland don't export their menus.
- GTK3/Qt apps that are already open switch Light/Dark the next time you open them.
- Dragging a window to a screen edge to tile it isn't supported yet (Hyprland doesn't report the
  drop); use `Super ←/→`.
- Two-finger back/forward only works in apps that support it themselves (Firefox, Chrome).
- Not yet tested on real NVIDIA hardware or external monitors; so far it is used daily on one machine.
  Bug reports are very welcome: please include your Fedora and Hyprland versions and the output of
  `hyprctl configerrors`.

Every shortcut, the architecture and how to customise it are documented (in Vietnamese) in
[hyprland/README.md](hyprland/README.md).

## Feedback and contributing

Found a bug or have an idea? Open an **Issue** on GitHub. Screenshots, support for other distributions
(Arch, openSUSE) and translations are all very welcome. If you change the installer, please test it on
a fresh user account.

## License and trademarks

The source code is released under [GPL-3.0-or-later](LICENSE). Third-party themes, fonts and software
keep their own licenses; see [CREDITS.md](CREDITS.md). The installer downloads them from their official
sources instead of bundling them.

macOS, Apple and Launchpad are trademarks of Apple Inc. MacLand is an independent project, not
affiliated with or endorsed by Apple. These names are used only to describe the style that inspired
the project.

### Packages for other distributions

See [hyprland/packages.txt](hyprland/packages.txt).
