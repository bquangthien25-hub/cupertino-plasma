import QtQuick
import qs

// Ô nhập chữ kiểu macOS. Enter / rời ô → accepted(text).
Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    signal accepted(string text)
    implicitWidth: 200; implicitHeight: 24
    radius: 6
    color: Theme.dark ? Theme.fg(0.07) : "white"
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? Qt.rgba(0.04, 0.52, 1, 0.8) : Theme.fg(0.12)
    function focusInput() { input.forceActiveFocus() }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 8; anchors.rightMargin: 8
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        clip: true
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        font.family: Theme.font; font.pixelSize: 12
        onAccepted: root.accepted(text)
        onEditingFinished: if (!root.password) root.accepted(text)
        Text {
            textFormat: Text.PlainText
            visible: input.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.placeholder
            color: Theme.textFaint
            font: input.font
        }
    }
}
