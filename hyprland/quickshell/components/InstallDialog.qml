import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// Hộp thoại kiểu macOS khi mở file .AppImage chưa cài:
//   [icon] Bạn muốn chuyển “Tên” vào thư mục Ứng dụng?
//          [Mở]  [Chuyển vào Ứng dụng]
PanelWindow {
    id: win
    visible: Installer.pendingAppImage !== ""
    screen: ShellState.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:dialog"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        MouseArea { anchors.fill: parent; onClicked: Installer.cancelAppImage() }
    }

    Rectangle {
        id: box
        anchors.centerIn: parent
        width: 300
        height: col.implicitHeight + 36
        radius: 14
        color: Theme.alertBg
        border.width: 1
        border.color: Theme.border
        scale: win.visible ? 1 : 0.9
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        focus: true
        Keys.onEscapePressed: Installer.cancelAppImage()
        Keys.onReturnPressed: Installer.installAppImage()
        Keys.onEnterPressed: Installer.installAppImage()
        MouseArea { anchors.fill: parent }   // chặn click xuyên xuống nền

        Column {
            id: col
            x: 18; y: 20
            width: parent.width - 36
            spacing: 12
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 64; height: 64
                source: Quickshell.iconPath("system-software-install", "application-x-executable")
                sourceSize: Qt.size(128, 128)
                smooth: true
            }
            Text {
                textFormat: Text.PlainText
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: Tr.t(`Move “${Installer.pendingName}” to the Applications folder?`,
                           `Chuyển “${Installer.pendingName}” vào thư mục Ứng dụng?`)
                color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
            }
            Text {
                textFormat: Text.PlainText
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: Tr.t("It will appear in Launchpad and Spotlight. To remove it later, hold an icon in Launchpad and click ✕.",
                           "App sẽ có trong Launchpad và Spotlight. Muốn gỡ: giữ chuột trên icon trong Launchpad rồi bấm ✕.")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
            }
            Item { width: 1; height: 2 }
            Row {
                width: parent.width
                spacing: 8
                DialogButton { width: (parent.width - 8) / 2; label: Tr.t("Open", "Mở"); onClicked: Installer.runAppImage() }
                DialogButton { width: (parent.width - 8) / 2; primary: true; label: Tr.t("Move", "Chuyển"); onClicked: Installer.installAppImage() }
            }
            Text {
                textFormat: Text.PlainText
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.t("Cancel", "Huỷ")
                color: Theme.accent; font.family: Theme.font; font.pixelSize: 12
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Installer.cancelAppImage() }
            }
        }
    }

    component DialogButton: Rectangle {
        id: b
        property string label: ""
        property bool primary: false
        signal clicked()
        height: 28; radius: 7
        color: primary ? (bm.pressed ? Qt.darker(Theme.accent, 1.15) : Theme.accent) : (bm.pressed ? Theme.fg(0.22) : Theme.fg(0.14))
        Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: b.label; color: b.primary ? "white" : Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: b.primary ? Font.DemiBold : Font.Normal }
        MouseArea { id: bm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }
}
