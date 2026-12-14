import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services

// Tệp trên màn hình nền (thư mục Desktop) như macOS: xếp cột từ góc trên bên phải xuống,
// nằm dưới mọi cửa sổ (layer Bottom), chỉ ở màn hình chính. Widget ở bên trái nên không đè nhau.
//   Bấm: chọn  ·  nhấp đúp: mở  ·  chuột phải: Mở / Hiện trong Finder / Chuyển vào Thùng rác
// Tắt: Cài đặt → Màn hình nền & Dock → "Hiện tệp trên màn hình nền".
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    visible: Prefs.desktopIcons && files.count > 0 && Quickshell.screens.length > 0
             && Quickshell.screens[0].name === modelData.name

    readonly property int cellW: 96
    readonly property int cellH: 100
    // chừa Menu Bar ở trên và Dock ở dưới
    readonly property int rows: Math.max(1, Math.floor((modelData.height - Theme.barHeight - 18 - Theme.dockIconMax - 40) / cellH))
    readonly property int cols: Math.max(1, Math.ceil(files.count / rows))

    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 12; right: 14 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cols * cellW
    implicitHeight: Math.max(1, Math.min(files.count, rows)) * cellH
    color: "transparent"
    WlrLayershell.namespace: "quickshell:desktopicons"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    property string dirUrl: ""
    Component.onCompleted: Qt.callLater(() => dirUrl = "file://" + SysInfo.desktopDir)
    Connections {
        target: SysInfo
        function onDesktopDirChanged() { win.dirUrl = "file://" + SysInfo.desktopDir }
    }

    property string selected: ""
    property string menuPath: ""

    FolderListModel {
        id: files
        // Đặt thư mục sau khi tạo xong: đặt ngay lúc khởi động thì model đôi khi báo 0 tệp
        // cho tới khi thư mục thay đổi.
        folder: win.dirUrl
        showDirsFirst: false
        showHidden: false
        sortField: FolderListModel.Name
        sortCaseSensitive: false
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

    // bấm chỗ trống trong vùng icon: bỏ chọn
    MouseArea { anchors.fill: parent; onClicked: win.selected = "" }

    Repeater {
        model: files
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
            x: win.implicitWidth - (col + 1) * win.cellW
            y: row * win.cellH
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
            MouseArea {
                anchors.fill: parent
                anchors.margins: 4
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    win.selected = cell.filePath;
                    if (mouse.button === Qt.RightButton) {
                        win.menuPath = cell.filePath;
                        const p = cell.mapToItem(win.contentItem, mouse.x, mouse.y);
                        menu.at = Qt.point(p.x, p.y);
                        menu.visible = true;
                    }
                }
                onDoubleClicked: mouse => { if (mouse.button === Qt.LeftButton) Apps.openPath(cell.filePath) }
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
        anchor.gravity: Edges.Bottom | Edges.Left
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
                MenuItem { text: Tr.t("Open", "Mở"); onTriggered: { menu.visible = false; Apps.openPath(win.menuPath) } }
                MenuItem { text: Tr.t("Show in Finder", "Hiện trong Finder"); onTriggered: { menu.visible = false; Apps.showInFinder(win.menuPath) } }
                MenuItem { separator: true }
                MenuItem {
                    text: Tr.t("Move to Trash", "Chuyển vào Thùng rác")
                    onTriggered: { menu.visible = false; win.selected = ""; Quickshell.execDetached(["gio", "trash", "--", win.menuPath]) }
                }
                MenuItem { separator: true }
                MenuItem { text: Tr.t("Hide Desktop Files…", "Ẩn tệp trên màn hình nền…"); onTriggered: { menu.visible = false; ShellState.openSettings("desktop") } }
            }
        }
    }
}
