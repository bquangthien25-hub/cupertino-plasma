import QtQuick
import qs
import qs.services

// Widget Lịch kiểu macOS: tên tháng màu đỏ, lưới ngày, hôm nay khoanh tròn đỏ.
WidgetCard {
    id: root
    pad: 12
    property date today: new Date()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.today = new Date() }

    // Tuần bắt đầu theo locale (vi/en-GB: thứ Hai; en-US: Chủ nhật)
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7          // 0 = CN
    readonly property var cells: {
        const y = today.getFullYear(), m = today.getMonth();
        const first = new Date(y, m, 1).getDay();
        const lead = (first - firstDay + 7) % 7;
        const days = new Date(y, m + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < lead; i++) out.push(0);
        for (let d = 1; d <= days; d++) out.push(d);
        return out;
    }
    readonly property var weekdays: {
        const out = [];
        for (let i = 0; i < 7; i++) {
            const n = Qt.locale().standaloneDayName((firstDay + i) % 7, Locale.NarrowFormat);
            out.push(Tr.vi ? ["CN", "T2", "T3", "T4", "T5", "T6", "T7"][(firstDay + i) % 7] : n.charAt(0));
        }
        return out;
    }

    Text {
        textFormat: Text.PlainText
        id: month
        text: (Tr.vi ? "THÁNG " + (root.today.getMonth() + 1)
                     : Qt.locale("en_US").standaloneMonthName(root.today.getMonth(), Locale.LongFormat).toUpperCase())
        color: Theme.red
        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
        font.letterSpacing: 0.3
    }
    Grid {
        anchors.top: month.bottom; anchors.topMargin: 6
        anchors.left: parent.left; anchors.right: parent.right
        columns: 7
        rowSpacing: 1
        readonly property real cw: width / 7
        Repeater {
            model: root.weekdays
            Text {
                textFormat: Text.PlainText
                required property var modelData
                width: parent.cw; height: 15
                text: modelData
                horizontalAlignment: Text.AlignHCenter
                color: Theme.textDim
                font.family: Theme.font; font.pixelSize: 9; font.weight: Font.DemiBold
            }
        }
        Repeater {
            model: root.cells
            Item {
                required property var modelData
                readonly property bool isToday: modelData === root.today.getDate()
                width: parent.cw; height: 17
                Rectangle {
                    anchors.centerIn: parent
                    width: 17; height: 17; radius: 8.5
                    color: Theme.red
                    visible: parent.isToday
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: modelData > 0 ? modelData : ""
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 10
                    font.weight: parent.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }
}
