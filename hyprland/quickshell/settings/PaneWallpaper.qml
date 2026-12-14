import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Hình nền: ảnh hiện tại + lưới ảnh từ /usr/share/backgrounds,
// ~/Pictures/Wallpapers và ~/Pictures. Bấm ảnh = đặt làm hình nền (Desktop + màn hình khoá).
// "Chọn video…": hình nền động (components/LiveWallpaper.qml), khung hình đầu cho màn hình khoá.
Column {
    id: root
    spacing: 22
    property string current: ""
    property string video: ""
    property var images: []
    readonly property string conf: Quickshell.env("HOME") + "/.config/cupertino-plasma/wallpaper.conf"

    FileView {
        path: root.conf
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const m = text().match(/^\$wallpaper\s*=\s*(.+)$/m);
            root.current = m ? m[1].trim() : "";
            const v = text().match(/^\$wallpaper_video\s*=\s*(.+)$/m);
            root.video = v ? v[1].trim() : "";
        }
    }
    Process {
        id: videoPicker
        command: ["zenity", "--file-selection", "--title=" + Tr.t("Choose a Video Wallpaper", "Chọn video làm hình nền"),
                  "--filename=" + Quickshell.env("HOME") + "/Videos/",
                  "--file-filter=" + Tr.t("Videos", "Video") + " | *.mp4 *.webm *.mkv *.mov *.m4v *.MP4 *.MOV"]
        stdout: StdioCollector { onStreamFinished: { const v = text.trim(); if (v !== "") root.apply(v) } }
    }
    Process {
        running: true
        command: ["sh", "-c", "P=\"$(xdg-user-dir PICTURES 2>/dev/null)\"; [ -n \"$P\" ] && [ \"$P\" != \"$HOME\" ] || P=\"$HOME/Pictures\"; find \"$HOME/.local/share/cupertino-plasma/hyprland/wallpapers\" /usr/share/backgrounds \"$P/Wallpapers\" \"$P\" -maxdepth 3 -type f "
                  + "\\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.jxl' \\) "
                  + "-not -path '*/Screenshots/*' 2>/dev/null | awk '!seen[$0]++' | head -160"]
        stdout: StdioCollector { onStreamFinished: root.images = text.trim().split("\n").filter(s => s !== "") }
    }
    function apply(path) {
        root.current = path;
        Quickshell.execDetached([SysInfo.scripts + "/set-wallpaper.sh", path]);
    }

    Row {
        width: parent.width
        spacing: 16
        Rectangle {
            width: 220; height: 138; radius: 10
            color: Theme.controlBg; clip: true
            Image { anchors.fill: parent; source: root.current ? "file://" + root.current : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(440, 276); asynchronous: true }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Text { textFormat: Text.PlainText; text: Tr.t("Current Wallpaper", "Hình nền hiện tại"); color: Theme.text; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text { textFormat: Text.PlainText; width: 300; elide: Text.ElideMiddle; text: (root.video || root.current).split("/").pop(); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12 }
            Text {
                textFormat: Text.PlainText
                text: root.video ? Tr.t("Live wallpaper — pauses with full-screen windows and in Low Power mode.", "Hình nền động — tạm dừng khi có cửa sổ toàn màn hình hoặc tiết kiệm pin.")
                                 : Tr.t("Used on the desktop and the lock screen.", "Dùng cho màn hình nền và màn hình khoá.")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
            }
            Item { width: 1; height: 4 }
            SButton { text: Tr.t("Choose Video…", "Chọn video…"); onClicked: videoPicker.running = true }
        }
    }

    Text { textFormat: Text.PlainText; text: Tr.t("Pictures", "Ảnh"); color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
    Flow {
        width: parent.width
        spacing: 12
        Repeater {
            model: root.images
            Rectangle {
                required property var modelData
                readonly property bool sel: modelData === root.current && root.video === ""
                width: (root.width - 36) / 4; height: width * 0.62
                // ảnh Qt không đọc được (vd. .jxl) → ẩn ô thay vì để trống
                visible: thumb.status !== Image.Error
                radius: 8
                color: Theme.controlBg
                border.width: sel ? 3 : 0
                border.color: Theme.accent
                Image {
                    id: thumb
                    anchors.fill: parent; anchors.margins: parent.sel ? 3 : 0
                    source: "file://" + modelData
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(320, 200)
                    asynchronous: true
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.apply(modelData) }
            }
        }
    }
}
