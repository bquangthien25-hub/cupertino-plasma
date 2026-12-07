import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Màn hình đăng nhập Cupertino — greeter cho greetd:
//   greetd → greeter/run.sh → start-hyprland -- -c greeter/hyprland.lua → quickshell -p greeter/
// Mỗi màn hình một lớp phủ toàn màn hình (đúng scale HiDPI); ô đăng nhập ở màn hình đang có con trỏ
// lúc khởi động, màn hình khác chỉ có hình nền như macOS. Cài / gỡ / chạy thử: scripts/greeter.sh
ShellRoot {
    id: shell
    // scripts/greeter.sh test: cửa sổ thường trong phiên đang dùng, không phủ màn hình
    readonly property bool windowed: (Quickshell.env("CUPERTINO_GREETER_WINDOWED") || "") !== ""
    readonly property string dataDir: Quickshell.env("CUPERTINO_GREETER_DATA") || "/var/lib/cupertino-greeter"
    property string wallUser: ""

    // chọn một lần lúc khởi động (con trỏ đi sang màn hình khác không làm ô đăng nhập nhảy theo)
    property string mainScreen: ""
    Component.onCompleted: {
        const f = Hyprland.focusedMonitor;
        mainScreen = f ? f.name : (Quickshell.screens.length ? Quickshell.screens[0].name : "");
    }

    LazyLoader {
        active: shell.windowed
        FloatingWindow {
            title: "Cupertino Login (test)"
            color: "#101014"
            implicitWidth: 1440
            implicitHeight: 900
            Login { anchors.fill: parent }
        }
    }

    Variants {
        model: shell.windowed ? [] : Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool main: modelData.name === shell.mainScreen
                || (shell.mainScreen === "" && modelData === Quickshell.screens[0])
            screen: modelData
            color: "#101014"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "cupertino-greeter"
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Loader {
                anchors.fill: parent
                sourceComponent: win.main ? loginC : backdropC
            }
            Component {
                id: loginC
                Login { onWallUserChanged: shell.wallUser = wallUser; Component.onCompleted: shell.wallUser = wallUser }
            }
            Component {
                id: backdropC
                Wallpaper { dataDir: shell.dataDir; user: shell.wallUser }
            }
        }
    }
}
