import QtQuick
import Quickshell

// Màn hình đăng nhập Cupertino — greeter cho greetd, chạy trong cage (kiosk Wayland):
//   greetd → greeter/run.sh → cage -s -d -m last -- quickshell -p /usr/share/cupertino-plasma/greeter
// cage phóng cửa sổ duy nhất ra toàn màn hình. Cài / gỡ / chạy thử: scripts/greeter.sh
ShellRoot {
    FloatingWindow {
        title: Quickshell.env("CUPERTINO_GREETER_TEST") ? "Cupertino Login (test)" : "Cupertino Login"
        color: "#101014"
        implicitWidth: 1440
        implicitHeight: 900
        Login { anchors.fill: parent }
    }
}
