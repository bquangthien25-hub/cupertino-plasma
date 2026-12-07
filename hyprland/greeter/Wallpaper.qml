import QtQuick
import QtQuick.Effects

// Hình nền làm mờ của màn hình đăng nhập: của người dùng (greeter.sh sync chép sang), không có thì
// hình nền mặc định, không có nữa thì nền xám đậm. Dùng cho cả màn hình chính lẫn màn hình phụ.
Item {
    id: wp
    property string dataDir: ""
    property string user: ""
    property int idx: 0
    readonly property var sources: [dataDir + "/" + user + "/wallpaper", dataDir + "/wallpaper"]
    onUserChanged: idx = 0

    Rectangle { anchors.fill: parent; color: "#1c1c22" }
    Image {
        id: img
        anchors.fill: parent
        visible: false
        source: wp.idx < wp.sources.length ? "file://" + wp.sources[wp.idx] : ""
        sourceSize.width: 1920          // làm mờ thì không cần nét; cố định để đổi cỡ không nạp lại ảnh
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        onStatusChanged: if (status === Image.Error) wp.idx++
    }
    MultiEffect {
        anchors.fill: parent
        source: img
        visible: img.status === Image.Ready
        blurEnabled: true
        blurMax: 64
        blur: 0.85
        brightness: -0.12
        saturation: 0.15
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
}
