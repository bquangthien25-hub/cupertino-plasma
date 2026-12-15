import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services

// Màn hình nền như Finder trên macOS: tệp trong thư mục Desktop xếp cột từ góc trên bên phải,
// nằm dưới mọi cửa sổ (layer Bottom), chỉ ở màn hình chính. Widget ở bên trái nên không đè nhau.
//   Bấm: chọn  ·  nhấp đúp / Enter mở  ·  Space: Xem nhanh (sushi)  ·  F2 / bấm tên khi đã chọn: đổi tên
//   Ctrl+Backspace / Delete: vào Thùng rác  ·  kéo tệp ra app khác / thả tệp vào màn hình nền
//   Chuột phải tệp: Mở / Xem nhanh / Đổi tên / Hiện trong Finder / Thùng rác
//   Chuột phải chỗ trống: Thư mục mới / Đổi hình nền / Sửa widget
// Ẩn tệp: Cài đặt → Màn hình nền & Dock → "Hiện tệp trên màn hình nền" (menu chỗ trống vẫn còn).
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    visible: Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name

    readonly property int cellW: 96
    readonly property int cellH: 100
    // chừa Menu Bar ở trên và Dock ở dưới
    readonly property int rows: Math.max(1, Math.floor((modelData.height - Theme.barHeight - 18 - Theme.dockIconMax - 40) / cellH))
    readonly property int cols: Math.max(1, Math.ceil(files.count / rows))

    // Phủ cả màn hình (để chuột phải chỗ trống có menu, thả tệp vào được); icon ở góc trên phải
    anchors { top: true; right: true; bottom: true; left: true }
    exclusionMode: ExclusionMode.Ignore
    readonly property int top0: Theme.barHeight + 12
    readonly property int right0: 14
    color: "transparent"
    WlrLayershell.namespace: "quickshell:desktopicons"
    WlrLayershell.layer: WlrLayer.Bottom
    // bấm vào màn hình nền thì nhận phím (Space, Enter, đổi tên…) — nhưng CHỈ khi chuột còn ở trên
    // màn hình nền (hoặc đang đổi tên). Bấm desktop không đổi cửa sổ active của Hyprland, nên bấm lại
    // đúng cửa sổ cũ (vd. VS Code) Hyprland không trả bàn phím: con trỏ vẫn nháy mà gõ không ăn.
    // Chuột rời sang cửa sổ → về None → Hyprland tự trả bàn phím cho cửa sổ đó.
    WlrLayershell.keyboardFocus: hover.hovered || renaming !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    HoverHandler { id: hover }

    property string dirUrl: ""
    Component.onCompleted: Qt.callLater(() => dirUrl = "file://" + SysInfo.desktopDir)
    Connections {
        target: SysInfo
        function onDesktopDirChanged() { win.dirUrl = "file://" + SysInfo.desktopDir }
    }

    property string selected: ""
    property string menuPath: ""
    property string renaming: ""          // tệp đang đổi tên (ô nhập thay cho nhãn)
    property string pendingRename: ""     // thư mục vừa tạo: đổi tên ngay khi nó hiện ra
    readonly property string dir: SysInfo.desktopDir

    function quickLook(path) { if (path) Quickshell.execDetached(["sushi", path]) }
    function trash(path) { if (!path) return; selected = ""; Quickshell.execDetached(["gio", "trash", "--", path]) }
    function startRename(path) { if (path) { selected = path; renaming = path } }
    function commitRename(path, name) {
        renaming = "";
        name = name.trim();
        const old = path.split("/").pop();
        if (name === "" || name === old || name.includes("/")) return;
        selected = dir + "/" + name;
        Quickshell.execDetached(["gio", "rename", "--", path, name]);
    }
    function newFolder() {
        const base = Tr.t("untitled folder", "thư mục không tên");
        const taken = [];
        for (let i = 0; i < files.count; i++) taken.push(files.get(i, "fileName"));
        let name = base;
        for (let n = 2; taken.includes(name); n++) name = base + " " + n;
        pendingRename = dir + "/" + name;
        Quickshell.execDetached(["mkdir", "--", pendingRename]);
    }
    // thả tệp từ app khác: chép (Ctrl) hoặc chuyển vào thư mục Desktop
    function dropUrls(urls, copy) {
        const paths = urls.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, "")))
                          .filter(p => p.startsWith("/") && p.substring(0, p.lastIndexOf("/")) !== dir);
        if (paths.length > 0) Quickshell.execDetached(["gio", copy ? "copy" : "move", "--"].concat(paths).concat([dir + "/"]));
    }

    FolderListModel {
        id: files
        // Đặt thư mục sau khi tạo xong: đặt ngay lúc khởi động thì model đôi khi báo 0 tệp
        // cho tới khi thư mục thay đổi.
        folder: win.dirUrl
        showDirsFirst: false
        showHidden: false
        sortField: FolderListModel.Name
        sortCaseSensitive: false
        onCountChanged: if (win.pendingRename !== "" && files.indexOf("file://" + win.pendingRename) >= 0) {
            win.startRename(win.pendingRename);
            win.pendingRename = "";
        }
    }

    readonly property var imageExt: ["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg", "avif"]
    function iconFor(name, isDir) {
        if (isDir) return "folder";
        const ext = name.includes(".") ? name.split(".").pop().toLowerCase() : "";
        const map = {
            pdf: "application-pdf", txt: "text-x-generic", md: "text-x-generic", log: "text-x-generic",
            zip: "package-x-generic", gz: "package-x-generic", xz: "package-x-generic", tar: "package-x-generic", "7z": "package-x-generic", rar: "package-x-generic",
            mp4: "video-x-generic", mkv: "video-x-generic", webm: "video-x-generic", mov: "video-x-generic",
            mp3: "audio-x-generic", flac: "audio-x-generic", ogg: "audio-x-generic", wav: "audio-x-generic", m4a: "audio-x-generic",
            doc: "x-office-document", docx: "x-office-document", odt: "x-office-document", rtf: "x-office-document",
            xls: "x-office-spreadsheet", xlsx: "x-office-spreadsheet", ods: "x-office-spreadsheet", csv: "x-office-spreadsheet",
            ppt: "x-office-presentation", pptx: "x-office-presentation", odp: "x-office-presentation",
            sh: "text-x-script", py: "text-x-script", desktop: "application-x-executable", appimage: "application-x-executable",
            rpm: "application-x-rpm", iso: "application-x-cd-image", html: "text-html"
        };
        return map[ext] || "text-x-generic";
    }

    // bấm chỗ trống: bỏ chọn · chuột phải: menu màn hình nền
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            win.selected = "";
            win.renaming = "";
            keys.forceActiveFocus();
            if (mouse.button === Qt.RightButton) {
                win.menuPath = "";
                menu.at = Qt.point(mouse.x, mouse.y);
                menu.visible = true;
            }
        }
    }
    DropArea {
        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: drop => {
            if (!drop.hasUrls) return;
            win.dropUrls(drop.urls, drop.proposedAction === Qt.CopyAction);
            drop.acceptProposedAction();
        }
    }
    Item {   // phím tắt khi màn hình nền đang có focus
        id: keys
        focus: true
        Keys.onPressed: ev => {
            if (win.renaming !== "" || win.selected === "") return;
            if (ev.key === Qt.Key_Space) win.quickLook(win.selected);
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) Apps.openPath(win.selected);
            else if (ev.key === Qt.Key_F2) win.startRename(win.selected);
            else if (ev.key === Qt.Key_Delete || (ev.key === Qt.Key_Backspace && (ev.modifiers & Qt.ControlModifier))) win.trash(win.selected);
            else if (ev.key === Qt.Key_Escape) win.selected = "";
            else return;
            ev.accepted = true;
        }
    }

    Repeater {
        model: Prefs.desktopIcons ? files : null
        delegate: Item {
            id: cell
            required property int index
            required property string fileName
            required property string filePath
            required property bool fileIsDir
            readonly property int col: Math.floor(index / win.rows)
            readonly property int row: index % win.rows
            readonly property bool sel: win.selected === filePath
            readonly property bool isImage: !fileIsDir && win.imageExt.includes(fileName.split(".").pop().toLowerCase())
            readonly property bool editing: win.renaming === filePath
            x: win.width - win.right0 - (col + 1) * win.cellW
            y: win.top0 + row * win.cellH
            width: win.cellW
            height: win.cellH

            Rectangle {   // nền chọn quanh icon, như Finder
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                width: 64; height: 64; radius: 8
                color: cell.sel ? Qt.rgba(0, 0, 0, 0.28) : "transparent"
            }
            IconImage {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: 56; height: 56
                visible: !cell.isImage
                source: Quickshell.iconPath(win.iconFor(cell.fileName, cell.fileIsDir), "text-x-generic")
                asynchronous: true
            }
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: 56; height: 56
                visible: cell.isImage
                source: cell.isImage ? "file://" + cell.filePath : ""
                sourceSize.width: 112
                sourceSize.height: 112
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            Rectangle {   // tên tệp: nền xanh khi chọn
                anchors.horizontalCenter: parent.horizontalCenter
                y: 70
                width: Math.min(label.implicitWidth + 10, win.cellW - 4)
                height: label.height + 2
                radius: 4
                visible: !cell.editing
                color: cell.sel ? Theme.accent : "transparent"
                Text {
                    id: label
                    textFormat: Text.PlainText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 1
                    width: Math.min(implicitWidth, win.cellW - 14)
                    text: cell.fileName
                    elide: Text.ElideMiddle
                    maximumLineCount: 2
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    horizontalAlignment: Text.AlignHCenter
                    color: "white"
                    style: cell.sel ? Text.Normal : Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.6)
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium
                }
            }
            Rectangle {   // ô đổi tên (Enter: đổi · Esc: thôi)
                visible: cell.editing
                z: 3
                anchors.horizontalCenter: parent.horizontalCenter
                y: 69
                width: win.cellW - 2
                height: Math.max(20, editor.contentHeight + 4)
                radius: 3
                color: Theme.dark ? "#2c2c2e" : "white"
                border.width: 2; border.color: Theme.accent
                TextInput {
                    id: editor
                    anchors.fill: parent; anchors.margins: 3
                    horizontalAlignment: TextInput.AlignHCenter
                    wrapMode: TextInput.WrapAnywhere
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectByMouse: true
                    font.family: Theme.font; font.pixelSize: 12
                    Keys.onReturnPressed: win.commitRename(cell.filePath, text)
                    Keys.onEnterPressed: win.commitRename(cell.filePath, text)
                    Keys.onEscapePressed: { win.renaming = ""; keys.forceActiveFocus() }
                    onActiveFocusChanged: if (!activeFocus && cell.editing) win.commitRename(cell.filePath, text)
                }
                onVisibleChanged: if (visible) {
                    editor.text = cell.fileName;
                    editor.forceActiveFocus();
                    // chọn phần tên, chừa đuôi tệp như Finder
                    const dot = cell.fileIsDir ? -1 : cell.fileName.lastIndexOf(".");
                    editor.select(0, dot > 0 ? dot : cell.fileName.length);
                }
            }
            // Kéo tệp ra app khác (text/uri-list)
            Item {
                id: dragProxy
                width: 56; height: 56
                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
                Drag.proposedAction: Qt.CopyAction
                Drag.mimeData: ({ "text/uri-list": "file://" + encodeURI(cell.filePath) + "\r\n" })
                Drag.imageSource: cell.isImage ? "file://" + cell.filePath : Quickshell.iconPath(win.iconFor(cell.fileName, cell.fileIsDir), "text-x-generic")
                Drag.active: cellMa.drag.active
            }
            MouseArea {
                id: cellMa
                anchors.fill: parent
                anchors.margins: 4
                enabled: !cell.editing
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                drag.target: dragProxy
                drag.threshold: 8
                onReleased: { dragProxy.x = 0; dragProxy.y = 0 }
                property bool wasSelected: false
                onPressed: mouse => { wasSelected = cell.sel && mouse.button === Qt.LeftButton; keys.forceActiveFocus() }
                onClicked: mouse => {
                    // bấm vào tên của tệp đã chọn = đổi tên (như Finder)
                    if (wasSelected && mouse.y > 64 && win.renaming === "") { renameDelay.restart(); return; }
                    win.selected = cell.filePath;
                    win.renaming = "";
                    if (mouse.button === Qt.RightButton) {
                        win.menuPath = cell.filePath;
                        const p = cell.mapToItem(win.contentItem, mouse.x, mouse.y);
                        menu.at = Qt.point(p.x, p.y);
                        menu.visible = true;
                    }
                }
                onDoubleClicked: mouse => { renameDelay.stop(); if (mouse.button === Qt.LeftButton) Apps.openPath(cell.filePath) }
                Timer { id: renameDelay; interval: 500; onTriggered: win.startRename(cell.filePath) }
            }
        }
    }

    PopupWindow {
        id: menu
        property point at: Qt.point(0, 0)
        visible: false
        color: "transparent"
        anchor.window: win
        anchor.rect.x: at.x
        anchor.rect.y: at.y
        anchor.gravity: at.x > win.width / 2 ? Edges.Bottom | Edges.Left : Edges.Bottom | Edges.Right
        implicitWidth: 220
        implicitHeight: mcol.implicitHeight + 10
        DeferredGrab { want: menu.visible; windows: [menu, win]; onCleared: menu.visible = false }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusMenu
            color: Theme.glassStrong
            LiquidGlass { radius: parent.radius }
            border.width: 1
            border.color: Theme.border
            Column {
                id: mcol
                y: 5
                width: parent.width
                readonly property bool onFile: win.menuPath !== ""
                // ── chuột phải vào tệp ──
                MenuItem { visible: mcol.onFile; text: Tr.t("Open", "Mở"); onTriggered: { menu.visible = false; Apps.openPath(win.menuPath) } }
                MenuItem { visible: mcol.onFile; text: Tr.t("Quick Look", "Xem nhanh"); shortcut: "Space"; onTriggered: { menu.visible = false; win.quickLook(win.menuPath) } }
                MenuItem { visible: mcol.onFile; separator: true }
                MenuItem { visible: mcol.onFile; text: Tr.t("Rename", "Đổi tên"); shortcut: "F2"; onTriggered: { menu.visible = false; win.startRename(win.menuPath) } }
                MenuItem { visible: mcol.onFile; text: Tr.t("Show in Finder", "Hiện trong Finder"); onTriggered: { menu.visible = false; Apps.showInFinder(win.menuPath) } }
                MenuItem { visible: mcol.onFile; separator: true }
                MenuItem { visible: mcol.onFile; text: Tr.t("Move to Trash", "Chuyển vào Thùng rác"); onTriggered: { menu.visible = false; win.trash(win.menuPath) } }
                // ── chuột phải chỗ trống ──
                MenuItem { visible: !mcol.onFile; text: Tr.t("New Folder", "Thư mục mới"); onTriggered: { menu.visible = false; win.newFolder() } }
                MenuItem { visible: !mcol.onFile; text: Tr.t("Open Desktop in Finder", "Mở màn hình nền trong Finder"); onTriggered: { menu.visible = false; Apps.openFolder(win.dir) } }
                MenuItem { visible: !mcol.onFile; separator: true }
                MenuItem { visible: !mcol.onFile; text: Tr.t("Change Wallpaper…", "Đổi hình nền…"); onTriggered: { menu.visible = false; ShellState.openSettings("wallpaper") } }
                MenuItem { visible: !mcol.onFile; text: Tr.t("Edit Widgets…", "Sửa widget…"); onTriggered: { menu.visible = false; ShellState.widgetEdit = true } }
                MenuItem { separator: true }
                MenuItem {
                    text: Prefs.desktopIcons ? Tr.t("Hide Desktop Files…", "Ẩn tệp trên màn hình nền…") : Tr.t("Show Desktop Files…", "Hiện tệp trên màn hình nền…")
                    onTriggered: { menu.visible = false; ShellState.openSettings("desktop") }
                }
            }
        }
    }
}
