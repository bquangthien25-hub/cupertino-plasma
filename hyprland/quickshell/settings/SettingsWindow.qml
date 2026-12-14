import QtQuick
import QtQuick.Controls
import Quickshell
import qs
import qs.components
import qs.services

// System Settings kiểu macOS: sidebar kính mờ (tìm kiếm, thẻ người dùng, các mục có icon
// vuông nhiều màu) + trang nội dung. Nút đèn giao thông tự vẽ ở góc sidebar như macOS
// (hyprbars không vẽ thanh cho cửa sổ này — hypr/conf/plugins.lua).
// Mở: ShellState.openSettings("<mục>") · IPC: quickshell ipc call settings open <mục>
FloatingWindow {
    id: win
    title: "System Settings"
    implicitWidth: 900
    implicitHeight: 640
    minimumSize: Qt.size(720, 480)
    color: "transparent"
    onVisibleChanged: if (!visible) { ShellState.settingsOpen = false; ShellState.closeSheet() }
    Connections { target: ShellState; function onSettingsPaneChanged() { ShellState.closeSheet() } }

    // Mục: id, tên, màu icon, glyph. Mọi trang đều tự làm (không cần GNOME/KDE Settings).
    readonly property var panes: [
        { id: "wifi", en: "Wi-Fi", vi: "Wi-Fi", tint: "#0a84ff", code: 0xF05A9 },
        { id: "bluetooth", en: "Bluetooth", vi: "Bluetooth", tint: "#0a84ff", code: 0xF00AF },
        { id: "network", en: "Network", vi: "Mạng", tint: "#0a84ff", code: 0xF059F },
        { sep: true },
        { id: "battery", en: "Battery", vi: "Pin", tint: "#30d158", code: 0xF0079 },
        { sep: true },
        { id: "general", en: "General", vi: "Cài đặt chung", tint: "#8e8e93", code: 0xF0493 },
        { id: "appearance", en: "Appearance", vi: "Giao diện", tint: "#3a3a3c", code: 0xF050E },
        { id: "desktop", en: "Desktop & Dock", vi: "Màn hình nền & Dock", tint: "#48484a", code: 0xF10A9 },
        { id: "displays", en: "Displays", vi: "Màn hình", tint: "#0a84ff", code: 0xF0379 },
        { id: "wallpaper", en: "Wallpaper", vi: "Hình nền", tint: "#32ade6", code: 0xF02E9 },
        { sep: true },
        { id: "notifications", en: "Notifications", vi: "Thông báo", tint: "#ff3b30", code: 0xF009A },
        { id: "sound", en: "Sound", vi: "Âm thanh", tint: "#ff2d55", code: 0xF057E },
        { id: "focus", en: "Focus", vi: "Tập trung", tint: "#5e5ce6", code: 0xF0594 },
        { sep: true },
        { id: "lock", en: "Lock Screen", vi: "Màn hình khoá", tint: "#48484a", code: 0xF033E },
        { id: "users", en: "Users & Groups", vi: "Người dùng & Nhóm", tint: "#0a84ff", code: 0xF0009 },
        { sep: true },
        { id: "keyboard", en: "Keyboard", vi: "Bàn phím", tint: "#8e8e93", code: 0xF030C },
        { id: "trackpad", en: "Trackpad & Mouse", vi: "Chuột & Bàn di chuột", tint: "#8e8e93", code: 0xF0741 },
        { id: "printers", en: "Printers & Scanners", vi: "Máy in & Máy quét", tint: "#8e8e93", code: 0xF042A }
    ]
    // Trang con (mở từ một trang khác; sidebar vẫn tô mục cha, nút ‹ quay về)
    readonly property var subPanes: [
        { id: "datetime", parent: "general", en: "Date & Time", vi: "Ngày & Giờ" },
        { id: "defaultapps", parent: "general", en: "Default Apps", vi: "Ứng dụng mặc định" },
        { id: "storage", parent: "general", en: "Storage", vi: "Dung lượng" },
        { id: "softwareupdate", parent: "general", en: "Software Update", vi: "Cập nhật phần mềm" },
        { id: "systemreport", parent: "about", en: "System Report", vi: "Báo cáo hệ thống" }
    ]
    function paneInfo(id) { return panes.find(p => p.id === id) || subPanes.find(p => p.id === id) || panes[0] }
    readonly property string sidebarId: (subPanes.find(p => p.id === ShellState.settingsPane) || {}).parent || ShellState.settingsPane
    function paneName(p) { return Tr.t(p.en, p.vi) }
    readonly property var current: paneInfo(ShellState.settingsPane)
    property string search: ""
    readonly property var visiblePanes: search === "" ? panes
        : panes.filter(p => !p.sep && (p.en + " " + p.vi).toLowerCase().includes(search.toLowerCase()))

    // Nút đèn giao thông: điều khiển chính cửa sổ này (tìm theo tiêu đề)
    readonly property string sel: 'title:^System Settings$'
    // Như mọi app khác (nút của hyprbars, Super+M, menu Cửa sổ): đi qua conf/windowfx.lua để có
    // hiệu ứng thu vào Dock + khôi phục đúng chỗ, và Zoom vừa vùng làm việc (không che Dock)
    function minimize() { Quickshell.execDetached(["hyprctl", "eval", `cupertino_minimize(hl.get_window("${sel}"))`]) }
    function zoom() { Quickshell.execDetached(["hyprctl", "eval", `cupertino_zoom(hl.get_window("${sel}"))`]) }   // 🟢 = Zoom (toàn màn hình: Super+F)

    Rectangle {   // nền nội dung (đặc), sidebar phủ lên bên trái
        anchors.fill: parent
        color: Theme.windowBg
    }

    // ── Sidebar ──
    Rectangle {
        id: sidebar
        width: 236
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        color: Theme.sidebarBg
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.hairline }

        TrafficLights {
            id: lights
            x: 14; y: 14
            onCloseClicked: ShellState.settingsOpen = false
            onMinimizeClicked: win.minimize()
            onZoomClicked: win.zoom()
        }

        // Tìm kiếm
        Rectangle {
            id: searchBox
            x: 10; y: 44
            width: parent.width - 20; height: 28
            radius: 7
            color: Theme.fg(0.07)
            border.width: searchInput.activeFocus ? 2 : 0
            border.color: Qt.rgba(0.04, 0.52, 1, 0.7)
            Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; code: 0xF0349; size: 14; color: Theme.textDim }
            TextInput {
                id: searchInput
                anchors.fill: parent; anchors.leftMargin: 28; anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text; selectionColor: Theme.accent
                font.family: Theme.font; font.pixelSize: 13
                onTextChanged: win.search = text
                Keys.onEscapePressed: text = ""
                Text {
                    textFormat: Text.PlainText
                    visible: searchInput.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: Tr.t("Search", "Tìm kiếm"); color: Theme.textFaint; font: searchInput.font
                }
            }
        }

        Flickable {
            anchors { top: searchBox.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left; right: parent.right }
            contentHeight: list.implicitHeight + 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
            Item {
            width: parent.width
            implicitHeight: list.implicitHeight
            // Vệt chọn trượt theo lò xo giữa các mục (thay vì nhảy tức thì)
            Rectangle {
                id: selHl
                property real targetY: -100
                property bool ready: false     // lần đặt đầu tiên không trượt
                x: 8; width: parent.width - 16; height: 30
                y: targetY
                radius: 6
                color: Theme.accent
                visible: targetY >= 0 && win.visiblePanes.some(p => !p.sep && p.id === win.sidebarId)
                Behavior on y { enabled: selHl.ready; SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.25 } }
                Timer { running: selHl.targetY >= 0 && !selHl.ready; interval: 60; onTriggered: selHl.ready = true }
            }
            Column {
                id: list
                width: parent.width
                // Thẻ người dùng (như Apple Account)
                Item {
                    visible: win.search === ""
                    width: parent.width; height: 58
                    Rectangle {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; anchors.bottomMargin: 6
                        radius: 8
                        color: win.sidebarId === "about" ? Theme.fg(0.1) : (um.containsMouse ? Theme.fg(0.05) : "transparent")
                    }
                    Rectangle {
                        id: avatar
                        x: 16; y: 6
                        width: 40; height: 40; radius: 20
                        color: "#636366"
                        clip: true
                        Image {
                            id: face
                            anchors.fill: parent
                            source: "file://" + Quickshell.env("HOME") + "/.face"
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(80, 80)
                            visible: status === Image.Ready
                        }
                        Text {
                            textFormat: Text.PlainText
                            visible: face.status !== Image.Ready
                            anchors.centerIn: parent
                            text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase()
                            color: "white"; font.family: Theme.font; font.pixelSize: 18; font.weight: Font.DemiBold
                        }
                    }
                    Column {
                        anchors.left: avatar.right; anchors.leftMargin: 10
                        anchors.verticalCenter: avatar.verticalCenter
                        Text { textFormat: Text.PlainText; text: About.fullName || Quickshell.env("USER"); color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { textFormat: Text.PlainText; text: Tr.t("This Computer", "Máy tính này"); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                    }
                    MouseArea { id: um; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.settingsPane = "about" }
                }
                Repeater {
                    model: win.visiblePanes
                    delegate: Item {
                        required property var modelData
                        width: list.width
                        height: modelData.sep ? 12 : 30
                        id: row
                        readonly property bool sel: !modelData.sep && modelData.id === win.sidebarId
                        function syncHl() { if (sel) selHl.targetY = y }
                        onSelChanged: { syncHl(); if (sel) bounce.restart() }
                        onYChanged: syncHl()
                        Component.onCompleted: syncHl()
                        Rectangle {   // nền khi rê chuột
                            visible: !modelData.sep && !row.sel
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                            radius: 6
                            color: rm.containsMouse ? Theme.fg(0.06) : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        Row {
                            visible: !modelData.sep
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9
                            SIcon {
                                id: icon
                                code: modelData.code || 0; tint: modelData.tint || "#888"; size: 22
                                // Nhấn: lún xuống; được chọn: nảy lên rồi rung nhẹ về chỗ
                                scale: rm.pressed ? 0.86 : 1
                                Behavior on scale { SpringAnimation { spring: 6; damping: 0.25; epsilon: 0.005 } }
                                SequentialAnimation {
                                    id: bounce
                                    NumberAnimation { target: icon; property: "rotation"; to: -10; duration: 70; easing.type: Easing.OutQuad }
                                    NumberAnimation { target: icon; property: "rotation"; to: 8; duration: 90; easing.type: Easing.InOutQuad }
                                    NumberAnimation { target: icon; property: "rotation"; to: -4; duration: 80; easing.type: Easing.InOutQuad }
                                    NumberAnimation { target: icon; property: "rotation"; to: 0; duration: 110; easing.type: Easing.OutBack }
                                }
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.sep ? "" : win.paneName(modelData)
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 13
                            }
                        }
                        MouseArea {
                            id: rm
                            anchors.fill: parent
                            enabled: !modelData.sep
                            hoverEnabled: true
                            onClicked: ShellState.settingsPane = modelData.id
                        }
                    }
                }
            }
            }
        }
    }

    // ── Nội dung ──
    Item {
        id: contentArea
        anchors { top: parent.top; bottom: parent.bottom; left: sidebar.right; right: parent.right }

        // Thanh công cụ: ‹ › + tiêu đề trang
        Item {
            id: toolbar
            width: parent.width; height: 52
            Row {
                x: 14; anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Glyph {
                    readonly property string up: win.current.parent || ""
                    code: 0xF0141; size: 20
                    color: up !== "" ? (backMa.containsMouse ? Theme.text : Theme.textDim) : Theme.textFaint
                    MouseArea { id: backMa; anchors.fill: parent; hoverEnabled: true; enabled: parent.up !== ""
                                cursorShape: Qt.PointingHandCursor; onClicked: ShellState.settingsPane = parent.up }
                }
                Glyph { code: 0xF0142; size: 20; color: Theme.textFaint }
            }
            Text {
                textFormat: Text.PlainText
                x: 72; anchors.verticalCenter: parent.verticalCenter
                text: ShellState.settingsPane === "about" ? Tr.t("About", "Giới thiệu") : win.paneName(win.current)
                color: Theme.text
                font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold
            }
        }

        Flickable {
            id: scroller
            anchors { top: toolbar.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
            contentHeight: page.height + 30
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
            Loader {
                id: page
                x: 24
                width: Math.min(scroller.width - 48, 620)
                anchors.horizontalCenter: undefined
                source: {
                    const p = ShellState.settingsPane;
                    if (p === "about") return "PaneAbout.qml";
                    const info = win.paneInfo(p);
                    const name = p.charAt(0).toUpperCase() + p.slice(1);
                    return "Pane" + name + ".qml";
                }
                onSourceChanged: scroller.contentY = 0
            }
        }
    }

    // ── Bảng phụ (sheet) phủ lên cửa sổ, vd. Chi tiết Wi-Fi ──
    Loader {
        anchors.fill: parent
        active: ShellState.settingsSheet !== ""
        source: ShellState.settingsSheet === "wifi-details" ? "WifiDetailsSheet.qml"
              : ShellState.settingsSheet === "storage-detail" ? "StorageSheet.qml"
              : ShellState.settingsSheet === "keyboard-shortcuts" ? "KeyboardShortcutsSheet.qml"
              : ShellState.settingsSheet === "input-sources" ? "InputSourcesSheet.qml" : ""
    }
}
