import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services

// Bảng chi tiết một nhóm trong Cài đặt → Cài đặt chung → Dung lượng (như macOS: bấm Tài liệu,
// Tải về… ra danh sách tệp lớn nhất, xoá ngay tại chỗ). Dữ liệu: scripts/storage-info.py --list <nhóm>.
// Tham số sheet (JSON): { id, en, vi, color, code, path }
Item {
    id: root
    anchors.fill: parent
    readonly property var cat: { try { return JSON.parse(ShellState.settingsSheetArg) } catch (e) { return ({}) } }
    readonly property bool isTrash: cat.id === "trash"

    property var items: []
    property int count: 0
    property bool loading: true
    property string hover: ""
    property string busyPath: ""
    property bool confirmEmpty: false

    function fmt(b) {
        if (b >= 1e12) return (b / 1e12).toFixed(2) + " TB";
        if (b >= 1e9) return (b / 1e9).toFixed(1) + " GB";
        if (b >= 1e6) return Math.round(b / 1e6) + " MB";
        if (b >= 1e3) return Math.round(b / 1e3) + " KB";
        return b + " B";
    }
    function date(t) { return Qt.formatDate(new Date(t * 1000), Tr.vi ? "d/M/yyyy" : "MMM d, yyyy") }
    readonly property real total: items.reduce((a, it) => a + it.size, 0)

    function load() { items = []; count = 0; loading = true; list.running = false; list.running = true }
    Component.onCompleted: load()
    onCatChanged: load()      // đổi nhóm khi bảng đang mở: không giữ danh sách của nhóm trước
    // Thư mục/tệp ẩn (.config, .local/…) là cấu hình và dữ liệu của app: xoá nhầm là hỏng app →
    // không có nút Thùng rác (trừ Bộ nhớ đệm: xoá luôn an toàn, app tự tạo lại)
    function deletable(it) { return cat.id === "caches" || !/(^|\/)\./.test(it.name) }
    Process {
        id: list
        command: [SysInfo.scripts + "/storage-info.py", "--list", root.cat.id || ""]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const j = JSON.parse(text); root.items = j.items; root.count = j.count } catch (e) { root.items = [] }
                root.loading = false;
            }
        }
    }
    // Chuyển vào Thùng rác (gio trash) rồi bỏ khỏi danh sách
    Process {
        id: trashProc
        property string path: ""
        onExited: code => {
            if (code === 0) { root.items = root.items.filter(it => it.path !== path); ShellState.storageDirty = true }
            root.busyPath = "";
        }
    }
    function moveToTrash(it) {
        if (busyPath !== "") return;
        busyPath = it.path;
        trashProc.path = it.path;
        trashProc.command = ["gio", "trash", "--", it.path];
        trashProc.running = true;
    }
    Process {
        id: emptyProc
        command: ["gio", "trash", "--empty"]
        onExited: { root.items = []; ShellState.storageDirty = true }
    }
    function showInFinder(p) { Apps.showInFinder(p) }

    Shortcut { sequence: "Escape"; onActivated: root.confirmEmpty ? root.confirmEmpty = false : ShellState.closeSheet() }

    // ── Nền mờ phủ cửa sổ ──
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel => wheel.accepted = true; onClicked: ShellState.closeSheet() }
    }

    Rectangle {
        id: panel
        width: Math.min(parent.width - 60, 700)
        height: Math.min(parent.height - 60, 540)
        anchors.centerIn: parent
        radius: 12
        color: Theme.sheetBg
        border.width: 1
        border.color: Theme.fg(0.12)
        clip: true
        scale: 0.96
        opacity: 0
        Component.onCompleted: { scale = 1; opacity = 1 }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
        MouseArea { anchors.fill: parent }   // bấm trong bảng không đóng bảng

        // ── Đầu bảng ──
        Row {
            id: head
            x: 20; y: 18
            spacing: 12
            SIcon { code: root.cat.code || 0xF024B; tint: root.cat.color || "#8e8e93"; size: 36; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { textFormat: Text.PlainText; text: Tr.t(root.cat.en || "", root.cat.vi || ""); color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold }
                Text {
                    textFormat: Text.PlainText
                    text: root.loading ? Tr.t("Calculating…", "Đang tính…")
                        : Tr.t(root.count + " items · " + root.fmt(root.total), root.count + " mục · " + root.fmt(root.total))
                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                }
            }
        }

        // ── Tiêu đề cột ──
        Item {
            id: cols
            x: 20; y: 72
            width: panel.width - 40; height: 22
            Text { textFormat: Text.PlainText; x: 36; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Name", "Tên"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold }
            Text { textFormat: Text.PlainText; x: parent.width - 270; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Date Modified", "Ngày sửa"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold }
            Text { textFormat: Text.PlainText; x: parent.width - 100; width: 90; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Size", "Dung lượng"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.hairline }
        }

        // ── Danh sách ──
        ListView {
            id: lv
            x: 20; y: cols.y + cols.height
            width: panel.width - 40
            height: panel.height - y - 62
            clip: true
            model: root.items
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: lv.width; height: 34
                radius: 6
                color: rm.containsMouse ? Theme.fg(0.06) : (index % 2 ? Theme.fg(0.025) : "transparent")
                opacity: root.busyPath === modelData.path ? 0.4 : 1
                MouseArea {
                    id: rm
                    anchors.fill: parent
                    hoverEnabled: true
                    onDoubleClicked: root.showInFinder(row.modelData.path)
                }
                Glyph {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    code: row.modelData.dir ? 0xF024B : 0xF0214
                    size: 16
                    color: row.modelData.dir ? "#5ac8fa" : Theme.textDim
                }
                Text {
                    textFormat: Text.PlainText
                    x: 36; width: parent.width - 36 - 282
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.name
                    elide: Text.ElideMiddle
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 13
                }
                Text {
                    textFormat: Text.PlainText
                    x: parent.width - 270; anchors.verticalCenter: parent.verticalCenter
                    visible: !rm.containsMouse || root.isTrash
                    text: root.date(row.modelData.mtime)
                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                }
                Text {
                    textFormat: Text.PlainText
                    x: parent.width - 100; width: 90; horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.fmt(row.modelData.size)
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                }
                // Nút khi rê chuột: Hiện trong Finder · Chuyển vào Thùng rác
                Row {
                    visible: rm.containsMouse && root.busyPath === ""
                    x: parent.width - 270     // thế chỗ cột ngày khi rê chuột
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Repeater {
                        model: root.isTrash ? [] : [
                            { code: 0xF0349, tip: Tr.t("Show in Finder", "Hiện trong Finder"), act: "show" }
                        ].concat(root.deletable(row.modelData)
                            ? [{ code: 0xF0A7A, tip: Tr.t("Move to Trash", "Chuyển vào Thùng rác"), act: "trash" }] : [])
                        Rectangle {
                            required property var modelData
                            width: 26; height: 24; radius: 6
                            color: bm.containsMouse ? (modelData.act === "trash" ? Theme.red : Theme.fg(0.14)) : Theme.fg(0.08)
                            Glyph { anchors.centerIn: parent; code: modelData.code; size: 14; color: bm.containsMouse && modelData.act === "trash" ? "white" : Theme.text }
                            MouseArea {
                                id: bm
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: modelData.act === "show" ? root.showInFinder(row.modelData.path) : root.moveToTrash(row.modelData)
                            }
                            ToolTip.visible: bm.containsMouse
                            ToolTip.text: modelData.tip
                            ToolTip.delay: 500
                        }
                    }
                }
            }
        }
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: lv
            visible: !root.loading && root.items.length === 0
            text: root.isTrash ? Tr.t("Trash is empty", "Thùng rác trống") : Tr.t("Nothing here", "Không có gì ở đây")
            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 14
        }
        BusyIndicator { anchors.centerIn: lv; running: root.loading; visible: running; width: 32; height: 32 }

        // ── Chân bảng ──
        Rectangle { y: panel.height - 56; width: panel.width; height: 1; color: Theme.hairline }
        Row {
            x: 20; y: panel.height - 44
            spacing: 8
            SButton {
                visible: !root.isTrash && (root.cat.path || "") !== ""
                text: Tr.t("Show in Finder", "Mở trong Finder")
                onClicked: Apps.openFolder(root.cat.path)
            }
            SButton {
                visible: root.isTrash && root.items.length > 0
                text: Tr.t("Empty Trash…", "Dọn sạch Thùng rác…")
                onClicked: root.confirmEmpty = true
            }
        }
        SButton {
            anchors.right: parent.right; anchors.rightMargin: 20
            y: panel.height - 44
            primary: true; implicitWidth: 90
            text: Tr.t("Done", "Xong")
            onClicked: ShellState.closeSheet()
        }

        // ── Hỏi lại trước khi dọn Thùng rác (không hoàn tác được) ──
        Rectangle {
            anchors.fill: parent
            visible: root.confirmEmpty
            color: Theme.scrim
            MouseArea { anchors.fill: parent }
            Rectangle {
                anchors.centerIn: parent
                width: 300; height: confirmCol.implicitHeight + 36; radius: 12
                color: Theme.sheetBg
                border.width: 1; border.color: Theme.fg(0.12)
                Column {
                    id: confirmCol
                    anchors.centerIn: parent
                    width: parent.width - 36
                    spacing: 10
                    SIcon { code: 0xF0A79; tint: "#98989d"; size: 40; anchors.horizontalCenter: parent.horizontalCenter }
                    Text {
                        textFormat: Text.PlainText
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                        text: Tr.t("Permanently erase the items in the Trash?", "Xoá vĩnh viễn các mục trong Thùng rác?")
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
                    }
                    Text {
                        textFormat: Text.PlainText
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                        text: Tr.t("You can't undo this action.", "Không thể hoàn tác thao tác này.")
                        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8; topPadding: 4
                        SButton { text: Tr.t("Cancel", "Huỷ"); implicitWidth: 110; onClicked: root.confirmEmpty = false }
                        SButton { text: Tr.t("Empty Trash", "Dọn sạch"); primary: true; implicitWidth: 110
                                  onClicked: { root.confirmEmpty = false; emptyProc.running = true } }
                    }
                }
            }
        }
    }
}
