import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

// Ảnh của một thông báo: ảnh đính kèm (vd. ảnh chụp màn hình) nếu đọc được, không thì icon app.
// Ảnh là đường dẫn tệp mà tệp đã bị xoá / đổi chỗ (thông báo cũ còn trong Trung tâm thông báo)
// → quay về icon app thay vì ô "thiếu ảnh" tím-đen.
Item {
    id: root
    property string image: ""      // n.image
    property string appIcon: ""    // n.appIcon: tên icon theme HOẶC đường dẫn tệp (notify-send -i /đường/dẫn.png)

    readonly property bool iconIsPath: appIcon.startsWith("/") || appIcon.startsWith("file://")
    // Quickshell đổi đường dẫn tệp thành "image://icon//home/…": bộ nạp icon trả ô tím-đen (không
    // báo lỗi) khi tệp không còn → đổi lại thành file:// để Image báo Error và ta dùng icon app.
    function asFile(s) {
        if (s.startsWith("image://icon//")) return "file://" + s.slice("image://icon/".length);
        if (s.startsWith("/")) return "file://" + s;
        return s;
    }
    readonly property string picture: image !== "" ? asFile(image) : iconIsPath ? asFile(appIcon) : ""
    readonly property bool showPicture: picture !== "" && pic.status !== Image.Error

    Image {
        id: pic
        anchors.fill: parent
        visible: root.showPicture
        source: root.picture
        sourceSize.width: width * 2; sourceSize.height: height * 2
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        clip: true
    }
    IconImage {
        anchors.fill: parent
        visible: !root.showPicture
        source: root.appIcon !== "" && !root.iconIsPath ? Quickshell.iconPath(root.appIcon, "dialog-information")
                                                        : Quickshell.iconPath("dialog-information")
    }
}
