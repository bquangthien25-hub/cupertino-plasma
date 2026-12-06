import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.services

// Menu ứng dụng trên Menu Bar kiểu macOS: [Tên app] Tệp Sửa Xem (Đi) Cửa sổ Trợ giúp.
// App Linux trên Wayland không xuất menu toàn cục, nên đây là bộ menu chuẩn của macOS:
// mỗi mục gửi phím tắt tương ứng tới cửa sổ đang dùng qua hàm cupertino_menu() của
// Hyprland (hypr/conf/mackeys.lua) — cùng quy tắc với phím ⌘ (terminal dùng Ctrl+Shift…).
// Đang mở một menu thì rê chuột sang tiêu đề khác sẽ chuyển menu, như macOS.
Row {
    id: root
    required property var barWindow
    required property string appName
    required property string appClass       // class Hyprland của cửa sổ đang focus ("" = màn hình nền)
    property string openMenu: ""
    spacing: 0

    readonly property bool isFinder: appClass === "" || /nautilus/i.test(appClass)
    readonly property var appWindows: appClass === "" ? []
        : Apps.clients.filter(c => c.class === appClass && c.workspace && c.workspace.id !== -99)

    function act(a) {
        openMenu = "";
        if (/^m:[a-z_]+$/.test(a)) Quickshell.execDetached(["hyprctl", "eval", `cupertino_menu("${a.slice(2)}")`]);
        else if (a === "spotlight") ShellState.toggleSpotlight();
        else if (a === "mission") ShellState.toggleMissionControl();
        else if (a === "launchpad") ShellState.toggleLaunchpad();
        else if (a === "about") ShellState.openSettings("about");
        else if (a === "settings") ShellState.openSettings("");
        else if (a === "help") Quickshell.execDetached(["xdg-open", "https://github.com/bquangthien25-hub/cupertino-plasma#readme"]);
        else if (a === "finder") Quickshell.execDetached(["nautilus", "--new-window"]);
        else if (a.startsWith("go:")) Quickshell.execDetached(["nautilus", "--new-window", a.slice(3)]);
        else if (a.startsWith("focus:")) Apps.focusAddress(a.slice(6));
    }

    readonly property string home: Quickshell.env("HOME")
    function sep() { return { sep: true } }
    function it(vi, en, sc, a, extra) { return Object.assign({ text: Tr.t(en, vi), sc: sc || "", act: a }, extra || {}) }

    readonly property var menus: {
        const app = appName;
        const out = [];
        out.push({ key: "app", title: app, bold: true, items: isFinder && appClass === "" ? [
            it("Giới thiệu về Finder", "About Finder", "", "about"),
            sep(),
            it("Cài đặt…", "Settings…", "⌘,", "settings"),
            sep(),
            it("Ẩn ứng dụng khác", "Hide Others", "⌥⌘H", "m:hide_others"),
            it("Hiện tất cả", "Show All", "", "m:show_all")
        ] : [
            it("Cài đặt…", "Settings…", "⌘,", "m:settings"),
            sep(),
            it("Ẩn " + app, "Hide " + app, "⌘H", "m:hide"),
            it("Ẩn ứng dụng khác", "Hide Others", "⌥⌘H", "m:hide_others"),
            it("Hiện tất cả", "Show All", "", "m:show_all"),
            sep(),
            it("Thoát " + app, "Quit " + app, "⌘Q", "m:quit")
        ] });
        out.push({ key: "file", title: Tr.t("File", "Tệp"), items: isFinder ? [
            it("Cửa sổ Finder mới", "New Finder Window", "⌘N", "finder"),
            it("Tab mới", "New Tab", "⌘T", "m:new_tab"),
            sep(),
            it("Đóng cửa sổ", "Close Window", "⌘W", "m:close")
        ] : [
            it("Cửa sổ mới", "New Window", "⌘N", "m:new_window"),
            it("Tab mới", "New Tab", "⌘T", "m:new_tab"),
            it("Mở…", "Open…", "⌘O", "m:open"),
            sep(),
            it("Đóng", "Close", "⌘W", "m:close"),
            it("Lưu", "Save", "⌘S", "m:save"),
            sep(),
            it("In…", "Print…", "⌘P", "m:print")
        ] });
        out.push({ key: "edit", title: Tr.t("Edit", "Sửa"), items: [
            it("Hoàn tác", "Undo", "⌘Z", "m:undo"),
            it("Làm lại", "Redo", "⇧⌘Z", "m:redo"),
            sep(),
            it("Cắt", "Cut", "⌘X", "m:cut"),
            it("Sao chép", "Copy", "⌘C", "m:copy"),
            it("Dán", "Paste", "⌘V", "m:paste"),
            it("Chọn tất cả", "Select All", "⌘A", "m:select_all"),
            sep(),
            it("Tìm…", "Find…", "⌘F", "m:find")
        ] });
        out.push({ key: "view", title: Tr.t("View", "Xem"), items: [
            it("Phóng to", "Zoom In", "⌘+", "m:zoom_in"),
            it("Thu nhỏ", "Zoom Out", "⌘−", "m:zoom_out"),
            it("Kích thước thực", "Actual Size", "⌘0", "m:actual_size"),
            sep(),
            it("Vào chế độ toàn màn hình", "Enter Full Screen", "⌃⌘F", "m:fullscreen")
        ] });
        if (isFinder) out.push({ key: "go", title: Tr.t("Go", "Đi"), items: [
            it("Gần đây", "Recents", "", "go:recent:///"),
            it("Tài liệu", "Documents", "", "go:" + home + "/Documents"),
            it("Màn hình nền", "Desktop", "", "go:" + home + "/Desktop"),
            it("Tải về", "Downloads", "", "go:" + home + "/Downloads"),
            it("Thư mục người dùng", "Home", "", "go:" + home),
            sep(),
            it("Ứng dụng", "Applications", "", "launchpad"),
            it("Thùng rác", "Trash", "", "go:trash:///")
        ] });
        const win = [
            it("Thu nhỏ", "Minimize", "⌘M", "m:minimize"),
            it("Thu phóng", "Zoom", "", "m:zoom"),
            it("Căn giữa", "Center", "", "m:center"),
            sep(),
            it("Mission Control", "Mission Control", "⌃↑", "mission"),
            it("Đưa tất cả ra trước", "Bring All to Front", "", "m:show_all")
        ];
        if (appWindows.length > 0) {
            win.push(sep());
            for (const c of appWindows.slice(0, 12))
                win.push({ text: c.title || app, sc: "", act: "focus:" + c.address, checked: c.focusHistoryID === 0 });
        }
        out.push({ key: "window", title: Tr.t("Window", "Cửa sổ"), items: win });
        out.push({ key: "help", title: Tr.t("Help", "Trợ giúp"), items: [
            it("Tìm kiếm", "Search", "⌘Space", "spotlight"),
            it("Trợ giúp " + app, app + " Help", "", "m:help"),
            sep(),
            it("Hướng dẫn Cupertino Plasma", "Cupertino Plasma Help", "", "help")
        ] });
        return out;
    }

    Repeater {
        model: root.menus
        delegate: BarButton {
            id: title
            required property var modelData
            readonly property bool isOpen: root.openMenu === modelData.key
            padding: 8
            active: isOpen
            onClicked: root.openMenu = isOpen ? "" : modelData.key
            HoverHandler { onHoveredChanged: if (hovered && root.openMenu !== "" && !title.isOpen) root.openMenu = title.modelData.key }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: title.modelData.title
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: title.modelData.bold ? Font.Bold : Font.Normal
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 220)
            }

            PopupWindow {
                id: pop
                visible: title.isOpen
                color: "transparent"
                anchor.window: root.barWindow
                anchor.item: title
                anchor.edges: Edges.Bottom | Edges.Left
                anchor.gravity: Edges.Bottom | Edges.Right
                anchor.margins.top: 3
                implicitWidth: Math.max(230, col.widest + 90)
                implicitHeight: col.implicitHeight + 10
                HyprlandFocusGrab {
                    active: pop.visible
                    windows: [pop, root.barWindow]
                    onCleared: if (root.openMenu === title.modelData.key) root.openMenu = ""
                }
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusMenu
                    color: Theme.glassStrong
                    border.width: 1
                    border.color: Theme.border
                    Column {
                        id: col
                        y: 5
                        width: parent.width
                        readonly property bool hasChecks: title.modelData.items.some(i => i.checked)
                        property real widest: 0
                        Repeater {
                            model: title.modelData.items
                            MenuItem {
                                required property var modelData
                                separator: modelData.sep === true
                                text: modelData.text || ""
                                shortcut: modelData.sc || ""
                                checked: modelData.checked === true
                                onTriggered: root.act(modelData.act)
                                TextMetrics { id: tw; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: (modelData.text || "") + "    " + (modelData.sc || "") }
                                Component.onCompleted: col.widest = Math.max(col.widest, tw.width)
                            }
                        }
                    }
                }
            }
        }
    }
}
