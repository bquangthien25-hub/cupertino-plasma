# input-remapper — cố ý để trống

Lớp phím **Command** kiểu macOS được làm thẳng trong Hyprland
(`hypr/conf/mackeys.lua`), không dùng preset input-remapper:

| Cửa sổ đang focus | `Cmd + C/V/X/Z/A/T/W/N/F/R…` gửi đi |
|---|---|
| Ứng dụng GUI | `Ctrl + <phím>` |
| Terminal (kitty, foot, Alacritty, Ghostty, WezTerm, Ptyxis, Console) | `Ctrl + Shift + <phím>` với C/V/T/W/N/F; phím khác bỏ qua |

`Ctrl + C` trong terminal vẫn là SIGINT.

**Vì sao không dùng input-remapper:** nó làm việc ở tầng evdev, không biết cửa
sổ nào đang focus nên không loại trừ được terminal. Nếu bật thêm một preset
`Super+C → Ctrl+C` thì phím sẽ bị đổi **hai lần** (input-remapper rồi Hyprland).

`install.sh` vì vậy **không** bật service `input-remapper`. Gói vẫn được cài
(packages.txt) để dùng cho việc khác (ví dụ chuột nhiều nút), khi đó tạo preset
bằng `input-remapper-gtk` — preset sẽ nằm trong thư mục `presets/` này.
