import QtQuick
import QtQuick.Effects

// Ảnh đại diện tròn: ảnh do scripts/greeter.sh sync chép sang, rồi tới ảnh của AccountsService,
// không có thì hình người xám như macOS.
Item {
    id: av
    property string user: ""
    property string dataDir: ""
    property string assets: ""
    property int idx: 0
    readonly property var sources: [dataDir + "/" + user + "/face", "/var/lib/AccountsService/icons/" + user]
    onUserChanged: idx = 0
    width: 120; height: width

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        visible: pic.status !== Image.Ready
        gradient: Gradient {
            GradientStop { position: 0; color: "#a2a2a8" }
            GradientStop { position: 1; color: "#6e6e74" }
        }
        Image {
            anchors.centerIn: parent
            width: parent.width * 0.62; height: width
            source: av.assets + "/users.svg"
            sourceSize: Qt.size(width * 2, height * 2)
            opacity: 0.95
        }
    }

    Image {
        id: pic
        anchors.fill: parent
        visible: false
        source: av.user !== "" && av.idx < av.sources.length ? "file://" + av.sources[av.idx] : ""
        sourceSize: Qt.size(av.width * 2, av.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        onStatusChanged: if (status === Image.Error) av.idx++
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: width / 2
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        visible: pic.status === Image.Ready
        source: pic
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
    }
}
