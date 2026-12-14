# Bộ icon Cupertino

Bộ icon riêng của dự án, có hai bản `Cupertino-Dark` và `Cupertino-Light`. Cả hai dùng chung
thư mục `own/`. Icon nào chưa có trong `own/` thì lấy của **Papirus** (gói `papirus-icon-theme`
của Fedora), nên bộ icon luôn đầy đủ dù bạn mới vẽ được vài cái.

`install-themes.sh` symlink hai thư mục này vào `~/.local/share/icons/`, nên icon bạn thêm vào
repo hiện ra ngay, không cần cài lại.

## Thêm một icon

1. Vẽ file **SVG** (khung vuông, ví dụ 64×64). Nên dùng một phong cách thống nhất cho mọi icon.
2. Đặt tên **đúng tên icon mà app dùng**, rồi chép vào thư mục theo loại:

   | Thư mục | Chứa gì | Ví dụ tên file |
   |---|---|---|
   | `own/scalable/apps/` | Icon app | `firefox.svg`, `org.gnome.Nautilus.svg`, `code.svg` |
   | `own/scalable/places/` | Thư mục | `folder.svg`, `folder-download.svg`, `user-trash.svg` |
   | `own/scalable/mimetypes/` | Loại tệp | `text-x-generic.svg`, `application-pdf.svg` |
   | `own/scalable/devices/` | Thiết bị | `drive-harddisk.svg`, `computer.svg` |
   | `own/scalable/status/` | Trạng thái | `dialog-information.svg` |
   | `own/scalable/actions/` | Hành động | `document-save.svg` |
   | `own/scalable/categories/` | Nhóm app | `applications-games.svg` |

3. Khởi động lại Quickshell hoặc đăng xuất rồi đăng nhập lại để thấy icon mới.

## Tìm tên icon của một app

```bash
grep -h '^Icon=' /usr/share/applications/*.desktop ~/.local/share/flatpak/exports/share/applications/*.desktop 2>/dev/null | sort -u
```

Ví dụ `Icon=org.gnome.Calculator` thì đặt tên file là `own/scalable/apps/org.gnome.Calculator.svg`.

## Lưu ý

- Chỉ dùng hình **tự vẽ** hoặc có giấy phép cho phép phát hành lại. Không chép icon của Apple,
  của macOS hay của theme khác vào đây.
- Icon dùng chung cho cả bản Sáng và Tối. Nếu một icon cần hai màu khác nhau, hãy làm nó đủ
  tương phản trên cả hai nền.
