import QtQuick
import qs
import qs.services

// Widget Lời nhắc: danh sách việc cần làm. Gõ ở dòng "Lời nhắc mới" rồi Enter để thêm,
// bấm vòng tròn để đánh dấu xong (mục xong mờ đi rồi biến mất sau vài giây, như macOS).
WidgetCard {
    id: root
    pad: 14
    interactive: false
    property var cfg: ({})
    signal dataEdited(var cfg)
    signal wantKeyboard(bool on)
    readonly property var items: cfg.items || []     // [{ t: "việc", done: false }]
    readonly property int open: items.filter(i => !i.done).length

    function save(items) { root.dataEdited(Object.assign({}, root.cfg, { items: items })) }
    function toggle(i) {
        const list = items.slice();
        list[i] = Object.assign({}, list[i], { done: !list[i].done });
        save(list);
        if (list[i].done) cleanup.restart();
    }
    Timer { id: cleanup; interval: 2500; onTriggered: root.save(root.items.filter(i => !i.done)) }

    Item {
        id: head
        width: parent.width
        height: 34
        Text {
            id: count
            textFormat: Text.PlainText
            text: root.open
            color: Theme.orange
            font.family: Theme.font; font.pixelSize: 26; font.weight: Font.DemiBold
        }
        Text {
            textFormat: Text.PlainText
            anchors.left: count.right; anchors.leftMargin: 8
            anchors.baseline: count.baseline
            text: Tr.t("Reminders", "Lời nhắc")
            color: Theme.orange
            font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
        }
    }
    Flickable {
        id: flick
        anchors { top: head.bottom; topMargin: 2; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            width: flick.width
            spacing: 4
            Repeater {
                model: root.items
                delegate: Row {
                    id: rowI
                    required property var modelData
                    required property int index
                    width: col.width
                    spacing: 8
                    opacity: modelData.done ? 0.45 : 1
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Rectangle {
                        width: 16; height: 16; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: rowI.modelData.done ? Theme.orange : "transparent"
                        border.width: rowI.modelData.done ? 0 : 1.5
                        border.color: Theme.textFaint
                        Glyph { anchors.centerIn: parent; visible: rowI.modelData.done; code: 0xF012C; size: 10; color: "white" }
                        MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: root.toggle(rowI.index) }
                    }
                    Text {
                        textFormat: Text.PlainText
                        width: parent.width - 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: rowI.modelData.t
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 13
                        font.strikeout: rowI.modelData.done
                    }
                }
            }
            Row {   // dòng thêm mới
                width: col.width
                spacing: 8
                Glyph { code: 0xF0415; size: 14; color: Theme.textFaint; anchors.verticalCenter: parent.verticalCenter }
                TextInput {
                    id: input
                    width: parent.width - 24
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.font; font.pixelSize: 13
                    clip: true
                    onActiveFocusChanged: root.wantKeyboard(activeFocus)
                    Text {
                        textFormat: Text.PlainText
                        visible: input.text === ""
                        text: Tr.t("New Reminder", "Lời nhắc mới")
                        color: Theme.textFaint
                        font: input.font
                    }
                    Keys.onReturnPressed: add()
                    Keys.onEnterPressed: add()
                    Keys.onEscapePressed: { input.text = ""; input.focus = false }
                    function add() {
                        const t = input.text.trim();
                        if (t !== "") root.save(root.items.concat([{ t: t, done: false }]));
                        input.text = "";
                    }
                }
            }
        }
    }
    function stopEditing() { input.focus = false }
}
