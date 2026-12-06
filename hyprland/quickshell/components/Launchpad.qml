import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services

// Launchpad: lưới toàn bộ ứng dụng trên nền làm mờ, gõ để lọc, cuộn để chuyển trang.
PanelWindow {
    id: win
    visible: ShellState.launchpadOpen
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.3)
    WlrLayershell.namespace: "quickshell:launchpad"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var apps: search.text.trim() === "" ? AppSearch.all : AppSearch.query(search.text, 200)
    // Lưới tự co theo không gian thật (màn nhỏ / scale lớn vẫn không chồng chữ):
    // mỗi ô cần tối thiểu ~96×92 px (icon + tên), tối đa 7×5 như macOS.
    readonly property int cols: Math.max(2, Math.min(7, Math.floor(viewport.width / 96)))
    readonly property int rows: Math.max(1, Math.min(5, Math.floor(viewport.height / 92)))
    readonly property int perPage: cols * rows
    readonly property int pages: Math.max(1, Math.ceil(apps.length / perPage))
    property int page: 0

    onVisibleChanged: if (visible) { search.text = ""; page = 0; search.forceActiveFocus(); }
    onAppsChanged: page = 0

    function close() { ShellState.launchpadOpen = false }
    function launch(e) { e.execute(); close() }

    MouseArea {
        anchors.fill: parent
        onClicked: win.close()
        onWheel: wheel => {
            if (wheel.angleDelta.y < 0 || wheel.angleDelta.x < 0) win.page = Math.min(win.page + 1, win.pages - 1);
            else win.page = Math.max(win.page - 1, 0);
        }
    }

    // ô tìm kiếm
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 48
        width: 260; height: 30; radius: 8
        color: Qt.rgba(1, 1, 1, 0.12)
        border.width: 1
        border.color: Theme.border
        Glyph { id: sg; x: 9; anchors.verticalCenter: parent.verticalCenter; code: 0xF002; size: 12; color: Theme.textDim }
        TextInput {
            id: search
            anchors.left: sg.right; anchors.leftMargin: 7
            anchors.right: parent.right; anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            font.family: Theme.font; font.pixelSize: 13
            clip: true
            Text { visible: search.text === ""; text: "Search"; color: Theme.textFaint; font: search.font }
            Keys.onEscapePressed: win.close()
            Keys.onReturnPressed: if (win.apps.length > 0) win.launch(win.apps[0])
            Keys.onRightPressed: win.page = Math.min(win.page + 1, win.pages - 1)
            Keys.onLeftPressed: win.page = Math.max(win.page - 1, 0)
        }
    }

    // lưới icon theo trang
    Item {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: 100
        anchors.bottomMargin: Math.min(140, parent.height * 0.18)
        anchors.leftMargin: parent.width * 0.1
        anchors.rightMargin: parent.width * 0.1
        clip: true

        Row {
            x: -win.page * viewport.width
            Behavior on x { NumberAnimation { duration: Theme.animNormal + 100; easing.type: Easing.OutCubic } }
            Repeater {
                model: win.pages
                delegate: Grid {
                    required property int index
                    readonly property int pageIndex: index
                    width: viewport.width
                    height: viewport.height
                    columns: win.cols
                    Repeater {
                        model: win.apps.slice(pageIndex * win.perPage, (pageIndex + 1) * win.perPage)
                        delegate: Item {
                            required property var modelData
                            width: viewport.width / win.cols
                            height: viewport.height / win.rows
                            IconImage {
                                id: appIcon
                                // chừa ~26 px cho tên app bên dưới
                                readonly property real s: Math.max(24, Math.min(parent.width * 0.62, parent.height - 30, 96))
                                width: s; height: s
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 4
                                source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                                asynchronous: true
                                mipmap: true
                                scale: am.pressed ? 0.9 : 1
                                Behavior on scale { NumberAnimation { duration: 80 } }
                            }
                            Text {
                                anchors.top: appIcon.bottom; anchors.topMargin: 6
                                width: parent.width - 10
                                anchors.horizontalCenter: parent.horizontalCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.name
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 12
                                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.4)
                            }
                            MouseArea { id: am; anchors.fill: parent; onClicked: win.launch(modelData) }
                        }
                    }
                }
            }
        }
    }

    // chấm trang
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.min(110, parent.height * 0.18) - 22
        spacing: 9
        visible: win.pages > 1
        Repeater {
            model: win.pages
            delegate: Rectangle {
                required property int index
                width: 7; height: 7; radius: 3.5
                color: index === win.page ? Theme.text : Theme.textFaint
                MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: win.page = index }
            }
        }
    }
}
