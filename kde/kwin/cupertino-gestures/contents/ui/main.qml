import QtQuick
import org.kde.kwin

// Cupertino Plasma — cử chỉ touchpad kiểu macOS cho KWin (Plasma 6).
// Các cử chỉ 4 ngón mặc định của KWin vẫn giữ nguyên; ở đây thêm bộ 3 ngón như macOS.
Item {
    id: root

    function kwinShortcut(name) { kwinCall.arguments = [name]; kwinCall.call(); }

    DBusCall {
        id: kwinCall
        service: "org.kde.kglobalaccel"
        path: "/component/kwin"
        dbusInterface: "org.kde.kglobalaccel.Component"
        method: "invokeShortcut"
    }
    DBusCall {
        id: launchpadCall   // Launchpad (Quickshell) qua unit systemd --user cupertino-launchpad-toggle.service
        service: "org.freedesktop.systemd1"
        path: "/org/freedesktop/systemd1"
        dbusInterface: "org.freedesktop.systemd1.Manager"
        method: "StartUnit"
        arguments: ["cupertino-launchpad-toggle.service", "replace"]
    }

    // Vuốt 3 ngón sang trái → sang desktop bên phải (hướng tự nhiên như macOS)
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Direction.Left
        fingerCount: 3
        deviceType: SwipeGestureHandler.Device.Touchpad
        onActivated: root.kwinShortcut("Switch One Desktop to the Right")
    }
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Direction.Right
        fingerCount: 3
        deviceType: SwipeGestureHandler.Device.Touchpad
        onActivated: root.kwinShortcut("Switch One Desktop to the Left")
    }
    // Vuốt 3 ngón lên → Mission Control (Overview)
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Direction.Up
        fingerCount: 3
        deviceType: SwipeGestureHandler.Device.Touchpad
        onActivated: root.kwinShortcut("Overview")
    }
    // Vuốt 3 ngón xuống → App Exposé (các cửa sổ của app hiện tại)
    SwipeGestureHandler {
        direction: SwipeGestureHandler.Direction.Down
        fingerCount: 3
        deviceType: SwipeGestureHandler.Device.Touchpad
        onActivated: root.kwinShortcut("ExposeClass")
    }
    // Chụm 4 ngón vào → Launchpad
    PinchGestureHandler {
        direction: PinchGestureHandler.Direction.Contracting
        fingerCount: 4
        onActivated: launchpadCall.call()
    }
    // Xoè 4 ngón ra → Show Desktop
    PinchGestureHandler {
        direction: PinchGestureHandler.Direction.Expanding
        fingerCount: 4
        onActivated: root.kwinShortcut("Show Desktop")
    }
}
