import QtQuick
import qs
import qs.services

// Widget Ghi chú: gõ thẳng vào widget, tự lưu (trong widgets.json qua DesktopWidgets).
// Cỡ nhỏ / vừa / lớn. Bấm vào chữ để sửa; bấm ra ngoài hoặc Esc để thôi.
WidgetCard {
    id: root
    pad: 14
    interactive: false              // bấm vào là sửa chữ, không mở app
    property var cfg: ({})
    signal dataEdited(var cfg)
    signal wantKeyboard(bool on)

    Row {
        id: head
        spacing: 6
        Glyph { code: 0xF039A; size: 13; color: Theme.yellow; anchors.verticalCenter: parent.verticalCenter }
        Text {
            textFormat: Text.PlainText
            text: Tr.t("Notes", "Ghi chú")
            color: Theme.yellow
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
        }
    }
    Flickable {
        id: flick
        anchors { top: head.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: edit.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: edit
            width: flick.width
            wrapMode: TextEdit.Wrap
            text: root.cfg.text || ""
            color: Theme.text
            selectionColor: Theme.accent
            font.family: Theme.font; font.pixelSize: root.size === "small" ? 13 : 14
            onActiveFocusChanged: root.wantKeyboard(activeFocus)
            onTextChanged: if (activeFocus) saveDelay.restart()
            onCursorRectangleChanged: {   // giữ con trỏ trong tầm nhìn
                if (cursorRectangle.y < flick.contentY) flick.contentY = cursorRectangle.y;
                else if (cursorRectangle.y + cursorRectangle.height > flick.contentY + flick.height)
                    flick.contentY = cursorRectangle.y + cursorRectangle.height - flick.height;
            }
            Keys.onEscapePressed: edit.focus = false
            Text {
                textFormat: Text.PlainText
                visible: edit.text === "" && !edit.activeFocus
                text: Tr.t("Click to write a note", "Bấm để ghi chú")
                color: Theme.textFaint
                font: edit.font
            }
        }
    }
    Timer {
        id: saveDelay
        interval: 600
        onTriggered: root.dataEdited(Object.assign({}, root.cfg, { text: edit.text }))
    }
    function stopEditing() { if (edit.activeFocus) { saveDelay.stop(); root.dataEdited(Object.assign({}, root.cfg, { text: edit.text })); edit.focus = false } }
}
