import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services

// "About This Computer" như macOS: cửa sổ nhỏ có hình máy (laptop / màn hình rời, mang hình nền hiện tại),
// tên máy, cỡ, rồi Chip · Đồ hoạ · Bộ nhớ · Hệ điều hành; "Thêm thông tin…" mở Cài đặt → Giới thiệu.
FloatingWindow {
    id: win
    title: "About This Computer"
    implicitWidth: 300
    implicitHeight: 480
    minimumSize: Qt.size(300, 480)
    maximumSize: Qt.size(300, 480)
    color: "transparent"
    onVisibleChanged: if (!visible) ShellState.aboutOpen = false
    Component.onCompleted: About.load()

    readonly property string sel: 'title:^About This Computer$'
    property string wallpaper: ""
    FileView {
        path: Quickshell.env("HOME") + "/.config/cupertino-plasma/wallpaper.conf"
        printErrors: false
        onLoaded: { const m = text().match(/^\$wallpaper\s*=\s*(.+)$/m); win.wallpaper = m ? m[1].trim() : "" }
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.windowBg
        border.width: 1
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: ShellState.aboutOpen = false

        TrafficLights {
            x: 14; y: 14
            canMinimize: false
            onCloseClicked: ShellState.aboutOpen = false
            onZoomClicked: {}
        }

        Column {
            id: top
            anchors.horizontalCenter: parent.horizontalCenter
            y: 48
            spacing: 0

            // ── Hình máy ──
            Rectangle {   // màn hình: viền đen, hình nền, thanh menu + Dock thu nhỏ
                id: screenArt
                anchors.horizontalCenter: parent.horizontalCenter
                width: 176; height: 116
                radius: 9
                color: "#111113"
                border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.5)
                Item {
                    anchors.fill: parent; anchors.margins: 5; anchors.topMargin: 6
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: win.wallpaper ? "file://" + win.wallpaper : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(352, 220)
                        asynchronous: true
                    }
                    Rectangle { width: parent.width; height: 5; color: Qt.rgba(1, 1, 1, 0.35) }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 3
                        width: parent.width * 0.5; height: 8; radius: 3
                        color: Qt.rgba(1, 1, 1, 0.35)
                    }
                }
                Rectangle { visible: About.laptop; anchors.horizontalCenter: parent.horizontalCenter; y: 2; width: 3; height: 3; radius: 1.5; color: "#2a2a2e" }
            }
            Rectangle {   // laptop: thân máy có khe mở nắp
                visible: About.laptop
                anchors.horizontalCenter: parent.horizontalCenter
                width: 212; height: 8; radius: 3
                gradient: Gradient {
                    GradientStop { position: 0; color: "#d4d4d8" }
                    GradientStop { position: 1; color: "#8e8e93" }
                }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 34; height: 3; radius: 1.5; color: "#a1a1a6" }
            }
            Rectangle {   // màn hình rời: cổ + chân đế
                visible: !About.laptop
                anchors.horizontalCenter: parent.horizontalCenter
                width: 30; height: 18; color: "#a1a1a6"
            }
            Rectangle {
                visible: !About.laptop
                anchors.horizontalCenter: parent.horizontalCenter
                width: 70; height: 5; radius: 2; color: "#8e8e93"
            }

            Item { width: 1; height: 20 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 260
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: About.product || About.model || About.host
                color: Theme.text; font.family: Theme.font; font.pixelSize: 22; font.weight: Font.Bold
            }
            Item { width: 1; height: 3 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: [About.vendor,
                       About.inch ? About.inch + Tr.t("-inch", " inch") : "",
                       About.laptop ? Tr.t("Laptop", "Máy xách tay") : Tr.t("Desktop", "Máy để bàn")].filter(x => x).join(", ")
                color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
            }
        }

        // ── Thông số: nhãn căn phải, giá trị căn trái (như macOS) ──
        Column {
            id: specs
            anchors.top: top.bottom; anchors.topMargin: 22
            x: 18; width: parent.width - 36
            spacing: 7
            Repeater {
                model: [
                    [Tr.t("Chip", "Chip"), About.cpu],
                    [Tr.t("Graphics", "Đồ hoạ"), About.gpu.split("|").join("\n")],
                    [Tr.t("Memory", "Bộ nhớ"), About.memory],
                    [Tr.t("Storage", "Ổ đĩa"), About.disk ? About.disk.replace(/([\d.,]+)([KMGT])/g, "$1 $2B").replace(" / ", Tr.t(" available of ", " trống / ")) : ""],
                    [About.osName || "OS", About.osVersion],
                    ["MacLand", About.cupertino]
                ].filter(r => r[1])
                delegate: Row {
                    required property var modelData
                    spacing: 8
                    Text {
                        width: 84
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                        text: modelData[0]
                        elide: Text.ElideRight
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                    }
                    Text {
                        width: specs.width - 92
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        textFormat: Text.PlainText
                        text: modelData[1]
                        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                    }
                }
            }
        }

        Rectangle {   // "Thêm thông tin…"
            id: more
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: foot.top; anchors.bottomMargin: 16
            width: moreText.implicitWidth + 28; height: 26; radius: 7
            color: moreMa.containsMouse ? Theme.tileHover : Theme.tile
            border.width: 1; border.color: Theme.fg(0.1)
            Text {
                id: moreText
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: Tr.t("More Info…", "Thêm thông tin…")
                color: Theme.text; font.family: Theme.font; font.pixelSize: 12
            }
            MouseArea {
                id: moreMa
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { ShellState.aboutOpen = false; ShellState.openSettings("about") }
            }
        }
        Text {
            id: foot
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 16
            textFormat: Text.PlainText
            text: "MacLand · Hyprland " + About.hyprland
            color: Theme.fg(0.35); font.family: Theme.font; font.pixelSize: 10
        }
    }
}
