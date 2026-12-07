import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// System Settings → Cài đặt chung → Dung lượng (tự làm, không cần baobab).
// Thanh dung lượng chia nhóm kiểu macOS + danh sách nhóm + gợi ý dọn dẹp.
// Dữ liệu: scripts/storage-info.py (df + du thư mục home, ~2 s).
Column {
    id: root
    spacing: 22

    property var info: null
    property bool busy: false
    property string cleaning: ""
    property string hoverId: ""            // nhóm đang trỏ chuột trên thanh          // id hành động dọn dẹp đang chạy
    function refresh() { if (!proc.running) { busy = true; proc.running = true } }
    Component.onCompleted: refresh()
    // đã xoá tệp trong bảng chi tiết → tính lại khi bảng đóng
    Connections {
        target: ShellState
        function onSettingsSheetChanged() {
            if (ShellState.settingsSheet === "" && ShellState.storageDirty) { ShellState.storageDirty = false; root.refresh() }
        }
    }

    // Dung lượng kiểu macOS: hệ thập phân (1 GB = 10⁹ byte)
    function fmt(b) {
        if (b >= 1e12) return (b / 1e12).toFixed(2) + " TB";
        if (b >= 1e9) return (b / 1e9).toFixed(b >= 1e11 ? 0 : 1) + " GB";
        if (b >= 1e6) return Math.round(b / 1e6) + " MB";
        if (b >= 1e3) return Math.round(b / 1e3) + " KB";
        return b > 0 ? b + " B" : Tr.t("Zero KB", "0 KB");
    }
    readonly property var meta: ({
        apps:      { en: "Applications", vi: "Ứng dụng", color: "#ff453a", code: 0xF003B },
        documents: { en: "Documents", vi: "Tài liệu", color: "#ff9f0a", code: 0xF0219 },
        downloads: { en: "Downloads", vi: "Tải về", color: "#ffd60a", code: 0xF01DA },
        photos:    { en: "Photos", vi: "Ảnh", color: "#30d158", code: 0xF02E9 },
        videos:    { en: "Videos", vi: "Video", color: "#64d2ff", code: 0xF0567 },
        music:     { en: "Music", vi: "Nhạc", color: "#ff375f", code: 0xF075A },
        developer: { en: "Developer", vi: "Lập trình", color: "#5e5ce6", code: 0xF0169 },
        vms:       { en: "Virtual Machines", vi: "Máy ảo", color: "#bf5af2", code: 0xF0379 },
        trash:     { en: "Trash", vi: "Thùng rác", color: "#98989d", code: 0xF0A79 },
        caches:    { en: "Caches", vi: "Bộ nhớ đệm", color: "#ac8e68", code: 0xF01BC },
        other:     { en: "Other Files", vi: "Tệp khác", color: "#8e8e93", code: 0xF024B },
        system:    { en: "System Data", vi: "Dữ liệu hệ thống", color: "#636366", code: 0xF0493 }
    })
    readonly property var rootDisk: info ? (info.disks.find(d => d.mount === info.root) || info.disks[0]) : null
    readonly property var cats: info ? info.categories.filter(c => c.size > 0) : []
    readonly property var sorted: cats.slice().sort((a, b) => b.size - a.size)
    function cat(id) { return info ? (info.categories.find(c => c.id === id) || { size: 0 }) : { size: 0 } }

    Process {
        id: proc
        command: [SysInfo.scripts + "/storage-info.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.info = JSON.parse(text) } catch (e) { console.warn("storage-info:", e) }
                root.busy = false;
            }
        }
        onExited: root.busy = false
    }
    // Dọn dẹp: chạy lệnh rồi đo lại
    Process {
        id: clean
        onExited: { root.cleaning = ""; root.refresh() }
    }
    function run(id, cmd) { if (clean.running) return; cleaning = id; clean.command = cmd; clean.running = true }

    SHero {
        code: 0xF02CA; tint: "#8e8e93"
        title: root.rootDisk ? Tr.t("System Disk", "Ổ hệ thống") + " · " + root.rootDisk.dev.replace("/dev/", "") : Tr.t("Storage", "Dung lượng")
        text: root.rootDisk
            ? Tr.t(root.fmt(root.rootDisk.used) + " of " + root.fmt(root.rootDisk.size) + " used · " + root.fmt(root.rootDisk.avail) + " available",
                   "Đã dùng " + root.fmt(root.rootDisk.used) + " / " + root.fmt(root.rootDisk.size) + " · còn trống " + root.fmt(root.rootDisk.avail))
            : Tr.t("Calculating…", "Đang tính…")
    }

    // ── Thanh dung lượng chia nhóm ──
    Column {
        width: parent.width
        spacing: 10
        Rectangle {
            id: bar
            width: parent.width; height: 22; radius: 6
            color: Theme.fg(0.08)
            clip: true
            Row {
                height: parent.height
                Repeater {
                    model: root.rootDisk ? root.cats : []
                    Rectangle {
                        required property var modelData
                        height: bar.height
                        width: Math.max(modelData.size / root.rootDisk.size * bar.width, 2)
                        color: (root.meta[modelData.id] || {}).color || Theme.textDim
                        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.windowBg; opacity: 0.6 }
                        MouseArea { anchors.fill: parent; hoverEnabled: true
                                    onContainsMouseChanged: root.hoverId = containsMouse ? modelData.id : (root.hoverId === modelData.id ? "" : root.hoverId) }
                    }
                }
            }
            Text {   // đang tính lần đầu
                anchors.centerIn: parent
                visible: !root.info
                text: Tr.t("Calculating…", "Đang tính…")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
            }
        }
        Flow {   // chú thích (trỏ vào thanh → chỉ hiện nhóm đó kèm dung lượng)
            width: parent.width
            height: implicitHeight
            spacing: 14
            Repeater {
                model: root.cats
                Row {
                    required property var modelData
                    spacing: 5
                    visible: root.hoverId === "" || root.hoverId === modelData.id
                    Rectangle { width: 9; height: 9; radius: 4.5; anchors.verticalCenter: parent.verticalCenter; color: root.meta[modelData.id].color }
                    Text { textFormat: Text.PlainText
                           text: Tr.t(root.meta[modelData.id].en, root.meta[modelData.id].vi) + (root.hoverId === modelData.id ? " · " + root.fmt(modelData.size) : "")
                           color: root.hoverId === modelData.id ? Theme.text : Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                }
            }
        }
    }

    // ── Gợi ý ──
    SGroup {
        title: Tr.t("Recommendations", "Gợi ý")
        SRow {
            iconCode: 0xF0A79; iconTint: "#98989d"
            title: Tr.t("Empty Trash", "Dọn sạch Thùng rác")
            subtitle: root.cat("trash").size > 0 ? root.fmt(root.cat("trash").size) : Tr.t("Trash is empty", "Thùng rác trống")
            SButton { text: root.cleaning === "trash" ? Tr.t("Emptying…", "Đang dọn…") : Tr.t("Empty", "Dọn sạch")
                      enabled: root.cleaning === "" && root.cat("trash").size > 0
                      onClicked: root.run("trash", ["gio", "trash", "--empty"]) }
        }
        SRow {
            iconCode: 0xF01BC; iconTint: "#ac8e68"
            title: Tr.t("Clear Thumbnail Cache", "Xoá ảnh xem trước đã lưu")
            subtitle: Tr.t("Thumbnails are recreated when needed", "Ảnh thu nhỏ sẽ tự tạo lại khi cần")
            SButton { text: root.cleaning === "thumbs" ? Tr.t("Clearing…", "Đang xoá…") : Tr.t("Clear", "Xoá")
                      enabled: root.cleaning === ""
                      onClicked: root.run("thumbs", ["sh", "-c", "rm -rf -- \"$HOME/.cache/thumbnails\""]) }
        }
        SRow {
            iconCode: 0xF003B; iconTint: "#ff453a"
            title: Tr.t("Remove Unused App Runtimes", "Gỡ thư viện app không còn dùng")
            subtitle: Tr.t("Flatpak runtimes no installed app needs", "Runtime Flatpak không app nào cần nữa")
            SButton { text: root.cleaning === "flatpak" ? Tr.t("Removing…", "Đang gỡ…") : Tr.t("Remove", "Gỡ")
                      enabled: root.cleaning === ""
                      onClicked: root.run("flatpak", ["sh", "-c", "flatpak uninstall --unused -y --noninteractive --user; flatpak uninstall --unused -y --noninteractive --system"]) }
        }
    }

    // ── Từng nhóm ──
    SGroup {
        title: Tr.t("Categories", "Các nhóm")
        footer: root.busy && root.info ? Tr.t("Updating…", "Đang cập nhật…") : ""
        Repeater {
            model: root.sorted
            SRow {
                required property var modelData
                readonly property var m: root.meta[modelData.id]
                iconCode: m.code; iconTint: m.color
                title: Tr.t(m.en, m.vi)
                subtitle: root.fmt(modelData.size)
                // như macOS: bấm nhóm → bảng tệp lớn nhất (settings/StorageSheet.qml), xoá tại chỗ.
                // Ứng dụng và Dữ liệu hệ thống không có danh sách tệp riêng.
                clickable: modelData.path !== ""
                onClicked: ShellState.openSheet("storage-detail", JSON.stringify({
                    id: modelData.id, en: m.en, vi: m.vi, color: m.color, code: m.code,
                    path: modelData.path.startsWith("/") ? modelData.path : "" }))
            }
        }
    }

    // ── Các ổ khác (USB, phân vùng dữ liệu…) ──
    SGroup {
        visible: root.info && root.info.disks.length > 1
        title: Tr.t("Other Volumes", "Ổ khác")
        Repeater {
            model: root.info ? root.info.disks.filter(d => d !== root.rootDisk) : []
            SRow {
                required property var modelData
                iconCode: 0xF02CA; iconTint: "#8e8e93"
                title: modelData.mount
                subtitle: modelData.dev.replace("/dev/", "") + " · " + modelData.fs
                clickable: true
                onClicked: Apps.openFolder(modelData.mount)
                Text { textFormat: Text.PlainText; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                       text: Tr.t(root.fmt(modelData.avail) + " available of " + root.fmt(modelData.size),
                                  "Trống " + root.fmt(modelData.avail) + " / " + root.fmt(modelData.size)) }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        SButton { text: root.busy ? Tr.t("Calculating…", "Đang tính…") : Tr.t("Recalculate", "Tính lại"); enabled: !root.busy; onClicked: root.refresh() }
    }
}
