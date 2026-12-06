pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Cài / gỡ ứng dụng kiểu macOS.
//  • AppImage: mở file → hộp thoại "Chuyển vào Ứng dụng" (components/InstallDialog.qml),
//    scripts/appimage.sh chuyển vào ~/Applications và tạo mục Launchpad/Spotlight.
//  • Launchpad: giữ chuột → icon rung, app gỡ được có nút ✕ (scripts/uninstall-app.sh):
//    Flatpak, AppImage, app RPM (hỏi mật khẩu; không gỡ nếu app khác cần nó).
//    App lõi (Finder, App Store, Cài đặt, Terminal…) không có ✕, như app hệ thống của macOS.
Singleton {
    id: root
    readonly property string scripts: Quickshell.env("HOME") + "/.local/share/cupertino-plasma/hyprland/scripts"

    // ── AppImage đang chờ người dùng chọn ──
    property string pendingAppImage: ""
    readonly property string pendingName: pendingAppImage === "" ? ""
        : pendingAppImage.split("/").pop().replace(/\.appimage$/i, "").replace(/[-_.]?(x86_64|amd64|aarch64|arm64|linux).*$/i, "")
    function askAppImage(path) { pendingAppImage = path }
    function installAppImage() { Quickshell.execDetached([scripts + "/appimage.sh", "install", pendingAppImage]); pendingAppImage = "" }
    function runAppImage() { Quickshell.execDetached([scripts + "/appimage.sh", "run", pendingAppImage]); pendingAppImage = "" }
    function cancelAppImage() { pendingAppImage = "" }

    // ── Loại của từng app: id → flatpak | appimage | rpm | protected | unknown ──
    // (scripts/uninstall-app.sh kinds, chạy nền lúc khởi động và khi danh sách app đổi)
    property var kinds: ({})
    function refresh() { if (!kindProc.running) kindProc.running = true; else pending = true }
    property bool pending: false
    Process {
        id: kindProc
        // dọn AppImage đã bị xoá trong Finder trước, rồi phân loại
        command: ["sh", "-c", "\"${0%/*}/appimage.sh\" cleanup; printf '%s\\n' \"$@\" | \"$0\" kinds", root.scripts + "/uninstall-app.sh"]
            .concat(DesktopEntries.applications.values.map(e => e.id))
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) {
                    const t = l.split("\t");
                    if (t.length === 2) m[t[0]] = t[1];
                }
                root.kinds = m;
            }
        }
        onExited: if (root.pending) { root.pending = false; running = true }
    }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { root.refresh() } }
    Component.onCompleted: refresh()

    function entryId(e) { return (e && e.id ? e.id : "").replace(/\.desktop$/, "") }
    function kind(e) {
        const id = entryId(e);
        if (id.startsWith("appimage-")) return "appimage";
        return kinds[id] || "";
    }
    // Như macOS: app tự cài (Flatpak, AppImage, RPM) có ✕; app lõi của hệ thống thì không
    function removable(e) { const k = kind(e); return k === "flatpak" || k === "appimage" || k === "rpm" }

    // ── Gỡ ──
    property string removing: ""          // id đang gỡ
    property string blockers: ""          // gói khác cần app này (khi không gỡ được)
    signal removed(string id, bool ok, int code)
    function uninstall(e) {
        const id = entryId(e);
        if (!removable(e) || removing !== "") return;
        removing = id; blockers = "";
        rm.command = [scripts + "/uninstall-app.sh", "remove", id];
        rm.running = true;
    }
    Process {
        id: rm
        // mã 3: stdout là danh sách gói khác cần app này
        stdout: StdioCollector { onStreamFinished: root.blockers = text.trim().split("\n").filter(x => x).join(", ") }
        onExited: code => {
            const id = root.removing;
            if (code !== 3) root.blockers = "";
            root.removing = "";
            root.removed(id, code === 0, code);
            root.refresh();
        }
    }
}
