# Cupertino Plasma

**Dùng Linux nhưng mê cái gọn gàng của macOS? Đây là bản desktop dành cho bạn.**

![Desktop Cupertino Plasma: Menu Bar, Dock, widget và cửa sổ với ba nút đèn giao thông](docs/screenshots/windows.jpg)

> [English below](#english) · Không liên quan đến Apple Inc. — xem [CREDITS.md](CREDITS.md).

Mình làm Cupertino Plasma vì một lý do rất đơn giản: thích sự mượt mà, chỉn chu của macOS, nhưng
không muốn rời Linux. Theme macOS trên mạng thì nhiều, nhưng phần lớn chỉ dừng ở chỗ *trông giống*.
Mở app lên, bấm nút vàng, vuốt touchpad… là lộ ngay.

Cupertino Plasma đi xa hơn một bộ theme. Nó biến một máy Fedora mới cài thành một desktop **trông
giống và dùng giống** macOS: Dock phóng to icon khi rê chuột, Launchpad, Spotlight, Control Center,
cử chỉ touchpad bám tay, ba nút đèn giao thông chạy đúng với mọi app, và một app Cài đặt hệ thống
riêng. Bạn vẫn là chủ hoàn toàn chiếc máy Linux của mình.

## Ảnh chụp

| | |
|---|---|
| ![Launchpad](docs/screenshots/launchpad.jpg) | ![Control Center](docs/screenshots/control-center.jpg) |
| **Launchpad** — mọi app trên nền mờ, vuốt qua trang | **Control Center** — Wi-Fi, Bluetooth, VPN, pin, độ sáng, âm lượng |
| ![Mission Control](docs/screenshots/mission-control.jpg) | ![Spotlight](docs/screenshots/spotlight.jpg) |
| **Mission Control** — xem mọi cửa sổ và Space | **Spotlight** — tìm app, tính nhanh |
| ![Cài đặt hệ thống](docs/screenshots/settings.jpg) | ![Desktop với widget](docs/screenshots/desktop.jpg) |
| **Cài đặt hệ thống** tự làm, kiểu macOS | **Desktop** với widget đồng hồ, lịch, thời tiết, pin |

*Ảnh chụp bản Hyprland trên Fedora 45.*

## Có gì bên trong

**Dock và Launchpad**
- Dock nổi, kính mờ, icon phóng to theo con trỏ. Mỗi app một icon; mở nhiều cửa sổ thì hiện nhiều chấm.
- Bấm app có nhiều cửa sổ → bảng chọn cửa sổ hiện ngay trên icon. App đang ở trước mặt thì bấm lần nữa
  để thu xuống Dock, với hiệu ứng "thần đèn".
- Kéo tệp thả lên icon app để mở bằng app đó, thả vào Thùng rác để xoá, thả vào Tải về để cất.
  Icon Tải về là một chồng ảnh xem trước các tệp mới nhất, đúng kiểu Stacks.
- Launchpad toàn màn hình trên nền mờ, vuốt qua trang theo đúng tay. Gõ là tìm. Giữ icon cho rung rồi
  bấm ✕ để gỡ app.

**Spotlight, Control Center, thông báo**
- `Super Space`: tìm app, tìm tệp theo tên **và theo nội dung bên trong**, tính nhanh, chạy lệnh.
  Gõ `5 km`, `100 usd`, `500k đ sang usd`, `37 độ c`… là ra ngay kết quả đổi đơn vị, tiền tệ (Enter để chép).
- Control Center: Wi-Fi, Bluetooth, VPN, độ sáng, âm lượng, chế độ pin, Sáng/Tối.
- Trung tâm thông báo có nhóm theo app, chế độ Tập trung, widget lịch và thời tiết.

**Cửa sổ như trên Mac**
- 🔴 🟡 🟢 nằm bên trái và **chạy thật** với mọi app: Chrome, Firefox, VS Code, app GTK4, Qt, Electron.
- 🟢 phóng vừa màn hình, không che Menu Bar; Dock tự ẩn (rê chuột xuống mép dưới để hiện). Bấm lần nữa để trả về cỡ cũ.
- Chia đôi màn hình: `Super ←` / `Super →`, hoặc menu Cửa sổ → Xếp sang trái/phải. Bấm lại để trả cỡ cũ.
- Vuốt hai ngón để lùi/tiến trong Firefox và Chrome. App khác thì gán "Lùi lại / Tiến tới" cho cử chỉ
  ba hoặc bốn ngón trong Cài đặt → Trackpad.
- Mission Control, chuyển Space bằng ba ngón tay, góc nóng.
- Thanh menu tự ẩn khi xem video/app toàn màn hình, chạm mép trên là hiện lại; hoặc ẩn luôn để app
  dùng hết màn hình (Cài đặt → Màn hình nền & Dock → Thanh menu).

**Màn hình đăng nhập, tiếng khởi động và app mặc định như macOS**
- Màn hình đăng nhập riêng (bản Hyprland, tuỳ chọn): hình nền làm mờ, đồng hồ lớn, ảnh đại diện,
  nút Ngủ / Khởi động lại / Tắt máy, chọn được phiên khác (GNOME…). Thay GDM, gỡ là trả lại GDM.
- Tiếng chuông ngắn khi đăng nhập (tự sáng tác, tắt được trong Cài đặt → Âm thanh).
- Thư mục mở bằng Finder, ảnh bằng Xem ảnh, PDF bằng Papers, văn bản bằng Text Editor, kể cả
  khi cài thêm kitty, GIMP hay ONLYOFFICE (các app này hay tự giành quyền mở).

**Thêm chút "độ" kiểu Compiz** (bật sẵn, tắt từng cái trong Cài đặt → Màn hình nền & Dock → Hiệu ứng)
- Chuyển Space xoay như khối lập phương.
- Bấm nút đỏ hay Alt+F4 thì cửa sổ bốc cháy thành tro.
- Mở app thì cửa sổ lượn tới, dựng dần lên.
- Alt+Tab kiểu Cover Flow: cửa sổ xếp nghiêng 3D có bóng phản chiếu (đổi về dải icon kiểu macOS được).

**Cài đặt hệ thống tự làm, không mượn app khác**
- Wi-Fi, Bluetooth, Mạng & VPN (nhập tệp WireGuard / OpenVPN), Pin, Âm thanh, Màn hình, Night Shift,
  Hình nền, Dock, Bàn phím & phím tắt, Chuột & touchpad, Máy in, Người dùng (đổi ảnh, đổi mật khẩu).
- **Dung lượng**: xem ổ đĩa đang bị cái gì chiếm, dọn Thùng rác và bộ nhớ đệm.
- **Cập nhật phần mềm**: app cập nhật ngay; gói hệ thống tải về rồi cài khi khởi động lại, giống
  macOS. Bộ giao diện Hyprland được giữ nguyên để một lần cập nhật không làm hỏng desktop.
- **Báo cáo hệ thống**, thời gian chờ màn hình khoá, góc nóng…

**Dành riêng cho người Việt**
- Gõ tiếng Việt có sẵn (Unikey). Chỉnh Telex/VNI, kiểm tra chính tả, kiểu bỏ dấu ngay trong Cài đặt.
- Giao diện tiếng Việt hoặc tiếng Anh, theo ngôn ngữ máy hoặc tự chọn.

**Những thứ nhỏ nhưng đáng giá**
- Chụp màn hình: `Print` cả màn hình, `Shift Print` hoặc `Super Shift S` chọn vùng. Ảnh tự lưu và
  copy sẵn, không bật cửa sổ nào làm phiền. Muốn vẽ chú thích thì bấm nút trên thông báo.
- Quay màn hình: `Super Alt R` chọn màn hình rồi quay, bấm lần nữa để dừng. Menu Bar hiện nút đỏ
  đếm giờ, bấm vào cũng dừng. Video lưu vào Video/Screen Recordings.
- Quick Look: chọn tệp, bấm Space để xem nhanh ảnh, PDF, video, cả tài liệu Word/Excel.
- Chữ trong mọi app và trang web hiển thị gọn như trên Mac.
- Bộ app đi kèm kiểu macOS: App Store, Mail, Lịch, Bản đồ, Ảnh, ONLYOFFICE…

## Hai phiên bản, chọn một

| | **KDE Plasma** — ổn định | **Hyprland** — beta |
|---|---|---|
| Hợp với | Dùng hằng ngày, muốn chắc chắn, cần đủ app và cài đặt của KDE | Muốn giống macOS nhất, thích cử chỉ bám tay 1:1 |
| Menu Bar | Thanh Plasma + menu toàn cục | Menu Bar tự viết, có menu ứng dụng và Control Center |
| Dock | Crystal Dock phóng to icon | Dock tự viết, hiệu ứng thu nhỏ bay về đúng icon |
| Cài đặt hệ thống | Của KDE | App Cài đặt riêng kiểu macOS |
| Gõ tiếng Việt | IBus Unikey | Fcitx5 Unikey |

**Chưa chắc thì chọn KDE Plasma.** Bản Hyprland là bản mình dùng hằng ngày và có nhiều tính năng
nhất, nhưng vẫn đang beta: mới chạy kỹ trên một máy, chưa thử nhiều cấu hình phần cứng.

**Mỗi máy chỉ cài một bản.** Hai bản cùng chỉnh theme, GTK và bộ gõ nên sẽ ghi đè nhau. Muốn đổi bản
thì dùng chức năng *Đổi bản* của trình cài.

## Cần gì để chạy

- **Fedora 44 hoặc 45.** Trình cài dùng `dnf`. Distro khác vẫn dùng được cấu hình, nhưng bạn phải tự
  cài gói (danh sách ở cuối trang).
- Bản KDE: Plasma 6 trên Wayland.
- Bản Hyprland: Hyprland 0.57 trở lên (trình cài tự lấy từ COPR `sdegler/hyprland`).
- Laptop hay máy bàn đều được. Nhiều màn hình thì mỗi màn có Menu Bar và Dock riêng. Màn tỉ lệ 1x,
  1.25x, 2x đều chạy. Bàn phím, thư mục (Tải về, Ảnh…) theo đúng cài đặt của máy. Máy không có pin,
  touchpad hay chỉnh độ sáng thì các mục đó tự ẩn.
- Card NVIDIA: cài driver từ RPM Fusion (`akmod-nvidia`) trước. Máy chỉ có card NVIDIA thì cấu hình
  tự bật các tuỳ chỉnh Hyprland khuyên dùng; laptop hai card thì vẫn để card Intel/AMD lo màn hình cho
  đỡ tốn pin.

## Cài đặt

### Cách 1 — bấm chuột, không cần gõ lệnh

1. Trên GitHub bấm **Code → Download ZIP** rồi giải nén. Nên để thư mục ở thư mục nhà
   (vd. `~/cupertino-plasma`), đừng để trong Tải về.
2. Mở thư mục và chạy trình cài:
   - **Dolphin (KDE):** nhấp đúp **Cài đặt Cupertino Plasma** → *Tiếp tục*.
   - **Files (GNOME):** chuột phải `setup.sh` → **Chạy như một chương trình**.
3. Chọn bản, để nguyên các mục được đánh dấu, bấm **Cài đặt**, nhập mật khẩu khi được hỏi.
4. **Đăng xuất**, ở màn hình đăng nhập chọn phiên **Plasma (Wayland)** hoặc **Hyprland**
   (không chọn "Hyprland (uwsm)").

Cài xong **đừng xoá thư mục đó**: desktop dùng trực tiếp từ nó.

### Cách 2 — dòng lệnh

Chạy bằng tài khoản thường, **không** dùng `sudo`. Trình cài tự hỏi mật khẩu khi cần.

```bash
git clone https://github.com/bquangthien25-hub/cupertino-plasma.git ~/cupertino-plasma
cd ~/cupertino-plasma
./install.sh                    # hỏi chọn bản rồi cài
./install.sh hyprland --all     # hoặc chỉ định luôn: hyprland / kde
```

| Lệnh | Làm gì |
|---|---|
| `./install.sh status` | Xem đang cài bản nào |
| `./install.sh update` | Lấy bản mới nhất và cài lại (không đụng gói hệ thống) |
| `./install.sh kde --switch` | Gỡ bản đang có, cài bản kia |
| `./install.sh uninstall` | Gỡ |

Tuỳ chọn thêm: `--packages`, `--themes`, `--apps`, `--login-screen` (màn hình đăng nhập riêng,
Hyprland), `--login-manager` (KDE), `--dry-run`,
`-y` (cài không hỏi). Xem đủ bằng `./install.sh --help`.

### Cập nhật và gỡ

Mở **Cupertino Plasma** trong Launchpad. Trên bản Hyprland còn vào được qua *Cài đặt → Giới thiệu*.
Ở đó bạn cập nhật, cài lại, đổi bản hoặc gỡ, tất cả bằng cửa sổ. Gỡ thì giao diện trở về như cũ;
gói, theme và app đã cài vẫn được giữ.

## Hỏi nhanh

**Có làm hỏng máy không?**
Trình cài chạy lại bao nhiêu lần cũng được. File nào bị thay đều được sao lưu vào
`~/.config_backup_<thời gian>/`. Phiên GNOME hay KDE cũ của bạn vẫn còn nguyên ở màn hình đăng nhập.

**Cập nhật Fedora xong có vỡ giao diện không?**
Bản Hyprland giữ nguyên bộ Hyprland/Quickshell khi cập nhật thường. Muốn lên bản mới thì chạy
`cupertino-update hyprland`: nó chụp snapshot, nâng cấp, kiểm tra cấu hình và tự quay lại bản cũ nếu
có lỗi.

**Phím tắt có phải học lại kiểu Mac không?**
Không. Copy/paste vẫn `Ctrl C / Ctrl V`, phím Super đóng vai ⌘ cho các thao tác hệ thống
(Spotlight, Launchpad, Mission Control…). Mọi phím tắt đổi được trong Cài đặt → Bàn phím.

**Máy mình là laptop Lenovo / ASUS / Dell…?**
Các tính năng theo phần cứng tự bật khi máy hỗ trợ: giới hạn sạc 80%, chỉ báo card rời NVIDIA, màn
hình nhỏ thì Dock tự thu gọn.

## Giới hạn hiện tại

Nói trước cho rõ, để bạn khỏi bất ngờ:

- Menu trên Menu Bar (bản Hyprland) là bộ menu chuẩn File · Edit · View…, không phải menu riêng của
  từng app, vì app Linux trên Wayland không xuất menu ra ngoài.
- App GTK3/Qt đang mở chỉ đổi Sáng/Tối ở lần mở sau.
- Chưa kéo cửa sổ ra mép màn hình để chia đôi được (Hyprland chưa báo sự kiện thả chuột); dùng `Super ←/→`.
- Vuốt hai ngón để lùi/tiến chỉ có ở app tự hỗ trợ (Firefox, Chrome).
- Bản KDE: hiệu ứng thu nhỏ bay về giữa Dock thay vì đúng icon; cử chỉ ba ngón chạy khi nhấc tay,
  chưa bám tay 1:1.
- Chưa thử trên máy NVIDIA thật và màn hình ngoài thật. Bản Hyprland mới được dùng hằng ngày trên một máy (Fedora 45). Rất mong anh em báo lỗi kèm phiên
  bản Fedora, Hyprland và kết quả `hyprctl configerrors`.

Chi tiết từng phím tắt, kiến trúc và cách tuỳ biến bản Hyprland: [hyprland/README.md](hyprland/README.md).

## Góp ý và hỗ trợ

Gặp lỗi hay muốn đề xuất tính năng, cứ mở **Issue** trên GitHub. Ảnh chụp màn hình, hỗ trợ distro
khác (Arch, openSUSE) và bản dịch đều rất được hoan nghênh. Nếu bạn sửa trình cài, nhớ thử trên một
tài khoản người dùng mới.

## Giấy phép và thương hiệu

Mã nguồn phát hành theo [GPL-3.0-or-later](LICENSE). Theme, font và phần mềm bên thứ ba giữ giấy phép
riêng của chúng, xem [CREDITS.md](CREDITS.md). Trình cài tải chúng từ nguồn chính thức chứ không đóng
gói kèm.

macOS, Apple và Launchpad là thương hiệu của Apple Inc. Cupertino Plasma là dự án độc lập, không liên
kết và không được Apple bảo trợ. Các tên này chỉ dùng để mô tả phong cách mà dự án lấy cảm hứng.

### Gói cần cho distro khác

- **KDE:** `plasma-workspace` (Plasma 6), `kvantum`, `crystal-dock`, `quickshell`, `qt6-qttools`,
  font `inter`, `ibus` + `ibus-unikey`, `git`, `curl`, `sassc`.
- **Hyprland:** xem [hyprland/packages.txt](hyprland/packages.txt).

---

## English

**Cupertino Plasma turns a fresh Fedora install into a desktop that looks *and works* like macOS,
while it stays your Linux machine.** Screenshots are in the [gallery above](#ảnh-chụp).

It goes beyond a theme pack:
- a magnifying Dock with one icon per app and a dot for each window;
- Launchpad, Control Center and a notification center;
- Spotlight that finds files by name and content and converts units and currencies;
- drag files onto Dock icons, plus a Downloads stack;
- side-by-side window tiling (`Super ←/→`);
- 1:1 touchpad gestures;
- traffic-light buttons that really work in every app (Chrome, Firefox, VS Code, GTK4, Qt, Electron);
- optional Compiz-style effects, on by default: desktop cube and a Cover Flow Alt+Tab;
- an optional macOS-style login screen (Hyprland edition, `--login-screen`) that replaces GDM:
  blurred wallpaper, big clock, user picture, Sleep/Restart/Shut Down and a session picker;
- its own macOS-style System Settings, covering Wi-Fi, VPN import, storage, software updates, printers,
  password change, Vietnamese input and more, without opening other apps.

**Two editions, install one per computer:**
- **KDE Plasma** (stable) is the safe choice for everyday use.
- **Hyprland** (beta) is the closest to macOS and has the most features. So far it has been used daily
  on one machine.

**Requirements:** Fedora 44/45. KDE needs Plasma 6 on Wayland; Hyprland needs 0.57+ (installed
automatically from COPR `sdegler/hyprland`).

**Install:** download the ZIP and run `setup.sh` (or double-click *Cupertino Plasma Setup* in Dolphin).
Or from a terminal, as your normal user (not `sudo`):

```bash
git clone https://github.com/bquangthien25-hub/cupertino-plasma.git ~/cupertino-plasma
cd ~/cupertino-plasma && ./install.sh
```

Then log out and choose **Plasma (Wayland)** or **Hyprland** (not "Hyprland (uwsm)"). Keep the folder:
the desktop runs from it.

- **Update, switch edition or remove:** open *Cupertino Plasma* from Launchpad, or run
  `./install.sh update | <edition> --switch | uninstall`.
- **Backups:** every replaced file is saved to `~/.config_backup_<time>/`, and your existing GNOME/KDE
  session is left untouched.
- **More detail:** see [hyprland/README.md](hyprland/README.md) for shortcuts and internals, and
  `./install.sh --help` for all options.

**Known limitations:**
- The menu bar shows standard menus, not each app's own menu.
- GTK3/Qt apps that are already open switch Light/Dark the next time you open them.
- KDE's minimize animation targets the middle of the Dock, and its 3-finger gestures trigger on release.

Bug reports are very welcome: please include your Fedora and Hyprland versions and `hyprctl configerrors`.

Licensed [GPL-3.0-or-later](LICENSE); third-party themes, fonts and programs keep their own licenses
([CREDITS.md](CREDITS.md)). macOS, Apple and Launchpad are trademarks of Apple Inc. This is an
independent project, not affiliated with or endorsed by Apple.
