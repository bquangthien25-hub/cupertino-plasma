import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.services

// Lịch sử clipboard (Super+V), kiểu Clipboard trong Spotlight của macOS Tahoe:
// ô tìm kiếm, danh sách bên trái (chữ + ảnh thu nhỏ), xem trước đầy đủ bên phải.
//   Enter: dán vào app đang dùng  ·  Shift+Enter: chỉ sao chép  ·  Delete: xoá mục  ·  Esc: đóng
// Dữ liệu: cliphist qua scripts/clipboard.py (autostart.lua lưu mọi lần copy).
PanelWindow {
    id: win
    visible: ShellState.clipboardOpen
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string helper: SysInfo.scripts + "/clipboard.py"
    property var items: []
    property bool loaded: false
    readonly property string q: input.text.trim().toLowerCase()
    readonly property var shown: q === "" ? items : items.filter(it => it.image !== ""
        ? Tr.t("image picture", "ảnh hình image").includes(q)
        : it.text.toLowerCase().includes(q))
    readonly property var current: list.currentIndex >= 0 && list.currentIndex < shown.length ? shown[list.currentIndex] : null

    Process {
        id: listProc
        command: [win.helper, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { win.items = JSON.parse(text) } catch (e) { win.items = [] }
                win.loaded = true;
                list.currentIndex = win.shown.length > 0 ? 0 : -1;
            }
        }
    }
    // Nội dung đầy đủ của mục chữ đang chọn (danh sách chỉ có bản rút gọn)
    property string fullText: ""
    Process {
        id: textProc
        property string forId: ""
        stdout: StdioCollector {
            onStreamFinished: { if (win.current && win.current.id === textProc.forId) win.fullText = text }
        }
    }
    onCurrentChanged: {
        fullText = current && current.image === "" ? current.text : "";
        if (current && current.image === "") {
            textProc.running = false;
            textProc.forId = current.id;
            textProc.command = [helper, "text", current.id];
            textProc.running = true;
        }
    }
    onShownChanged: list.currentIndex = shown.length > 0 ? 0 : -1

    onVisibleChanged: {
        if (visible) {
            input.text = "";
            loaded = false;
            listProc.running = true;
            input.forceActiveFocus();
        }
    }

    function close() { ShellState.clipboardOpen = false }
    // Đưa mục lên clipboard; paste = true thì dán luôn vào cửa sổ đang dùng (sau khi bảng đóng
    // và cửa sổ lấy lại bàn phím). cupertino_menu("paste") tự chọn Ctrl+V / Ctrl+Shift+V cho terminal.
    function accept(paste) {
        const it = current;
        if (!it) return;
        close();
        Quickshell.execDetached(["sh", "-c",
            '"$0" copy "$1" && { [ "$2" = 1 ] || exit 0; sleep 0.15; hyprctl eval \'cupertino_menu("paste")\'; }',
            helper, it.id, paste ? "1" : "0"]);
    }
    function remove() {
        const it = current;
        if (!it) return;
        const i = list.currentIndex;
        items = items.filter(x => x.id !== it.id);
        list.currentIndex = Math.min(i, shown.length - 1);
        Quickshell.execDetached([helper, "delete", it.id]);
    }
    function clearAll() {
        items = [];
        Quickshell.execDetached([helper, "clear"]);
    }

    MouseArea { anchors.fill: parent; onClicked: win.close() }

    Rectangle {
        id: box
        width: Math.min(780, parent.width - 48)
        height: Math.min(460, parent.height - 80)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        radius: Theme.radiusPanel
        color: Theme.glass
        LiquidGlass { radius: parent.radius }
        border.width: 1
        border.color: Theme.border
        clip: true
        scale: win.visible ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }

        // ── Ô tìm kiếm ──
        Item {
            id: head
            width: parent.width
            height: 56
            Glyph {
                id: icon
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                code: 0xF0EA   // clipboard
                size: 20
                color: Theme.textDim
            }
            TextInput {
                id: input
                anchors.left: icon.right; anchors.leftMargin: 14
                anchors.right: clearBtn.left; anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.font
                font.pixelSize: 22
                font.weight: Font.Light
                clip: true
                Text {
                    textFormat: Text.PlainText
                    visible: input.text === ""
                    text: Tr.t("Search Clipboard", "Tìm trong Clipboard")
                    color: Theme.textFaint
                    font: input.font
                }
                Keys.onEscapePressed: win.close()
                Keys.onReturnPressed: event => win.accept(!(event.modifiers & Qt.ShiftModifier))
                Keys.onEnterPressed: event => win.accept(!(event.modifiers & Qt.ShiftModifier))
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onTabPressed: list.incrementCurrentIndex()
                Keys.onDeletePressed: win.remove()
            }
            Text {
                id: clearBtn
                textFormat: Text.PlainText
                anchors.right: parent.right; anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: win.items.length > 0
                text: Tr.t("Clear All", "Xoá tất cả")
                color: clearMa.containsMouse ? Theme.text : Theme.textDim
                font.family: Theme.font; font.pixelSize: 12
                MouseArea { id: clearMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: win.clearAll() }
            }
        }
        Rectangle { id: sep; anchors.top: head.bottom; width: parent.width; height: 1; color: Theme.separator }

        // ── Trống ──
        Column {
            anchors.centerIn: body
            spacing: 8
            visible: win.loaded && win.shown.length === 0
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; code: 0xF0EA; size: 34; color: Theme.textFaint }
            Text {
                textFormat: Text.PlainText
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.items.length === 0 ? Tr.t("Nothing copied yet", "Chưa copy gì") : Tr.t("No Results", "Không có kết quả")
                color: Theme.textDim
                font.family: Theme.font; font.pixelSize: 14
            }
        }

        Item {
            id: body
            anchors { top: sep.bottom; left: parent.left; right: parent.right; bottom: foot.top }

            // ── Danh sách ──
            ListView {
                id: list
                anchors { top: parent.top; bottom: parent.bottom; left: parent.left; topMargin: 6; bottomMargin: 6 }
                width: Math.round(parent.width * 0.42)
                clip: true
                model: win.shown
                currentIndex: -1
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationWraps: false
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sel: ListView.isCurrentItem
                    width: list.width
                    height: 44
                    Rectangle {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 4 }
                        radius: 8
                        color: row.sel ? Theme.accent : rowMa.containsMouse ? Theme.hover : "transparent"
                        Rectangle {
                            id: thumb
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 30; height: 30; radius: 6
                            color: Theme.controlBg
                            clip: true
                            Image {
                                anchors.fill: parent
                                visible: row.modelData.image !== ""
                                source: row.modelData.image !== "" ? "file://" + row.modelData.image : ""
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 60
                                asynchronous: true
                                cache: false
                            }
                            Glyph {
                                anchors.centerIn: parent
                                visible: row.modelData.image === ""
                                code: /^(https?:\/\/|www\.)\S+$/.test(row.modelData.text.trim()) ? 0xF0C1 : 0xF15C   // link / text
                                size: 14
                                color: Theme.textDim
                            }
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.left: thumb.right; anchors.leftMargin: 10
                            anchors.right: parent.right; anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: row.modelData.image !== "" ? Tr.t("Image", "Ảnh") + " · " + row.modelData.size
                                                             : row.modelData.text.replace(/\s+/g, " ").trim()
                            color: row.sel ? "white" : Theme.text
                            font.family: Theme.font; font.pixelSize: 13
                        }
                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: list.currentIndex = row.index
                            onDoubleClicked: { list.currentIndex = row.index; win.accept(true) }
                        }
                    }
                }
            }
            Rectangle { id: vsep; anchors.left: list.right; anchors.leftMargin: 4; height: parent.height; width: 1; color: Theme.separator; visible: win.shown.length > 0 }

            // ── Xem trước ──
            Item {
                anchors { left: vsep.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 16 }
                visible: win.current !== null
                Image {
                    anchors.fill: parent
                    visible: win.current !== null && win.current.image !== ""
                    source: visible ? "file://" + win.current.image : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }
                Flickable {
                    anchors.fill: parent
                    visible: win.current !== null && win.current.image === ""
                    contentHeight: preview.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Text {
                        id: preview
                        textFormat: Text.PlainText
                        width: parent.width
                        wrapMode: Text.WrapAnywhere
                        text: win.fullText.length > 20000 ? win.fullText.slice(0, 20000) + "…" : win.fullText
                        color: Theme.text
                        font.family: /[{};<>=]|^\s{2,}/m.test(win.fullText) ? Theme.fontMono : Theme.font
                        font.pixelSize: 13
                    }
                }
            }
        }

        // ── Gợi ý phím ──
        Rectangle { anchors.bottom: foot.top; width: parent.width; height: 1; color: Theme.separator }
        Item {
            id: foot
            anchors.bottom: parent.bottom
            width: parent.width
            height: 30
            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: Tr.t("↩ Paste   ⇧↩ Copy   ⌦ Delete   esc Close", "↩ Dán   ⇧↩ Chỉ sao chép   ⌦ Xoá   esc Đóng")
                color: Theme.textFaint
                font.family: Theme.font; font.pixelSize: 11
            }
        }
    }
}
