import QtQuick
import Quickshell.Hyprland

// HyprlandFocusGrab bật trễ một nhịp. Bật grab cùng lúc với `visible` của PopupWindow thì
// Quickshell gửi danh sách bề mặt cho Hyprland TRƯỚC khi popup có wl_surface → popup không
// nằm trong grab, Hyprland chặn luôn chuột vào chính menu (mục menu không bấm được).
// Dùng: DeferredGrab { want: menu.visible; windows: [menu, bar]; onCleared: ... }
HyprlandFocusGrab {
    id: g
    property bool want: false
    property bool ready: false
    active: want && ready
    onWantChanged: if (want) armer.restart(); else { armer.stop(); ready = false; }
    property Timer armer: Timer { interval: 40; onTriggered: g.ready = g.want }
}
