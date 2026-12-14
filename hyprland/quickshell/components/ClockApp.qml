import QtQuick
import QtQuick.Controls
import Quickshell
import qs
import qs.services

// App Đồng hồ kiểu macOS: Giờ thế giới · Báo thức · Bấm giờ · Hẹn giờ (dữ liệu: services/Clock.qml).
// Mở: bấm widget Đồng hồ / Báo thức, hoặc quickshell ipc call clock open [world|alarms|stopwatch|timers].
FloatingWindow {
    id: win
    title: "Clock"
    implicitWidth: 620
    implicitHeight: 500
    minimumSize: Qt.size(520, 420)
    color: "transparent"
    onVisibleChanged: if (!visible) ShellState.clockOpen = false

    readonly property string sel: 'title:^Clock$'
    function minimize() { Quickshell.execDetached(["hyprctl", "eval", `cupertino_minimize(hl.get_window("${sel}"))`]) }
    function zoom() { Quickshell.execDetached(["hyprctl", "eval", `cupertino_zoom(hl.get_window("${sel}"))`]) }

    // Thành phố chọn thêm (múi giờ IANA)
    readonly property var cityList: [
        ["Asia/Ho_Chi_Minh", "Ho Chi Minh City", "TP. Hồ Chí Minh"], ["Asia/Bangkok", "Bangkok", "Bangkok"],
        ["Asia/Singapore", "Singapore", "Singapore"], ["Asia/Shanghai", "Beijing", "Bắc Kinh"],
        ["Asia/Hong_Kong", "Hong Kong", "Hồng Kông"], ["Asia/Taipei", "Taipei", "Đài Bắc"],
        ["Asia/Seoul", "Seoul", "Seoul"], ["Asia/Tokyo", "Tokyo", "Tokyo"], ["Asia/Kolkata", "New Delhi", "New Delhi"],
        ["Asia/Dubai", "Dubai", "Dubai"], ["Europe/Moscow", "Moscow", "Moskva"], ["Europe/Istanbul", "Istanbul", "Istanbul"],
        ["Europe/Berlin", "Berlin", "Berlin"], ["Europe/Paris", "Paris", "Paris"], ["Europe/London", "London", "Luân Đôn"],
        ["Europe/Madrid", "Madrid", "Madrid"], ["Europe/Rome", "Rome", "Rome"], ["Europe/Amsterdam", "Amsterdam", "Amsterdam"],
        ["America/New_York", "New York", "New York"], ["America/Chicago", "Chicago", "Chicago"],
        ["America/Denver", "Denver", "Denver"], ["America/Los_Angeles", "Los Angeles", "Los Angeles"],
        ["America/Toronto", "Toronto", "Toronto"], ["America/Mexico_City", "Mexico City", "Thành phố Mexico"],
        ["America/Sao_Paulo", "São Paulo", "São Paulo"], ["Australia/Sydney", "Sydney", "Sydney"],
        ["Australia/Melbourne", "Melbourne", "Melbourne"], ["Pacific/Auckland", "Auckland", "Auckland"],
        ["Africa/Cairo", "Cairo", "Cairo"], ["Africa/Johannesburg", "Johannesburg", "Johannesburg"],
        ["Pacific/Honolulu", "Honolulu", "Honolulu"], ["UTC", "UTC", "UTC"]
    ]
    function cityName(z) {
        const c = cityList.find(x => x[0] === z);
        return c ? Tr.t(c[1], c[2]) : z.split("/").pop().replace(/_/g, " ");
    }
    function two(n) { return String(n).padStart(2, "0") }
    function hm(d) { return two(d.getHours()) + ":" + two(d.getMinutes()) }
    function dur(ms, cs) {   // h:mm:ss hoặc mm:ss(.cc)
        const t = Math.max(0, Math.floor(ms / 10));
        const c = t % 100, s = Math.floor(t / 100) % 60, m = Math.floor(t / 6000) % 60, h = Math.floor(t / 360000);
        return (h > 0 ? h + ":" + two(m) : two(m)) + ":" + two(s) + (cs ? "," + two(c) : "");
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.windowBg
        border.width: 1
        border.color: Theme.border

        TrafficLights {
            id: lights
            x: 14; y: 14
            onCloseClicked: ShellState.clockOpen = false
            onMinimizeClicked: win.minimize()
            onZoomClicked: win.zoom()
        }
        SSegmentedLocal {
            id: tabs
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10
            value: ShellState.clockTab
            options: [{ value: "world", label: Tr.t("World Clock", "Giờ thế giới") },
                      { value: "alarms", label: Tr.t("Alarms", "Báo thức") },
                      { value: "stopwatch", label: Tr.t("Stopwatch", "Bấm giờ") },
                      { value: "timers", label: Tr.t("Timers", "Hẹn giờ") }]
            onPicked: v => ShellState.clockTab = v
        }
        Rectangle {   // nút + (thêm thành phố / báo thức)
            anchors.right: parent.right; anchors.rightMargin: 14
            y: 10
            width: 28; height: 24; radius: 6
            visible: ShellState.clockTab === "world" || ShellState.clockTab === "alarms"
            color: plusMa.containsMouse ? Theme.hover : "transparent"
            Glyph { anchors.centerIn: parent; code: 0xF0415; size: 16; color: Theme.text }
            MouseArea { id: plusMa; anchors.fill: parent; hoverEnabled: true; onClicked: ShellState.clockTab === "world" ? cityPicker.open() : alarmSheet.openNew() }
        }
        Rectangle { y: 44; width: parent.width; height: 1; color: Theme.separator }

        Item {
            id: page
            anchors { fill: parent; topMargin: 45 }

            // ── Giờ thế giới ──
            ListView {
                anchors.fill: parent
                anchors.margins: 12
                visible: ShellState.clockTab === "world"
                clip: true
                spacing: 6
                model: Clock.cities
                delegate: Rectangle {
                    id: cr
                    required property string modelData
                    readonly property date t: Clock.cityTime(modelData, Clock.now)
                    readonly property int diffH: Math.round(((Clock.offsets[modelData] || 0) - (Clock.offsets.local || 0)) / 3600)
                    width: ListView.view.width
                    height: 64; radius: 10
                    color: crMa.containsMouse ? Theme.tile : "transparent"
                    MouseArea { id: crMa; anchors.fill: parent; hoverEnabled: true }
                    Column {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        Text {
                            textFormat: Text.PlainText
                            text: (cr.t.getDate() === Clock.now.getDate() ? Tr.t("Today", "Hôm nay")
                                  : cr.t > Clock.now ? Tr.t("Tomorrow", "Ngày mai") : Tr.t("Yesterday", "Hôm qua"))
                                  + ", " + (cr.diffH === 0 ? Tr.t("same time", "cùng giờ") : (cr.diffH > 0 ? "+" : "") + cr.diffH + Tr.t(" h", " giờ"))
                            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                        }
                        Text { textFormat: Text.PlainText; text: win.cityName(cr.modelData); color: Theme.text; font.family: Theme.font; font.pixelSize: 18 }
                    }
                    Text {
                        anchors.right: delCity.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: win.hm(cr.t)
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 34; font.weight: Font.Light
                        font.features: { "tnum": 1 }
                    }
                    Glyph {
                        id: delCity
                        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        code: 0xF0156; size: 14
                        color: Theme.textDim
                        opacity: crMa.containsMouse || delMa.containsMouse ? 1 : 0
                        MouseArea { id: delMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: Clock.removeCity(cr.modelData) }
                    }
                }
            }

            // ── Báo thức ──
            ListView {
                anchors.fill: parent
                anchors.margins: 12
                visible: ShellState.clockTab === "alarms"
                clip: true
                spacing: 6
                model: Clock.alarms
                delegate: Rectangle {
                    id: ar
                    required property var modelData
                    width: ListView.view.width
                    height: 70; radius: 10
                    color: arMa.containsMouse ? Theme.tile : "transparent"
                    MouseArea { id: arMa; anchors.fill: parent; hoverEnabled: true; onDoubleClicked: alarmSheet.openEdit(ar.modelData) }
                    Column {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        opacity: ar.modelData.on ? 1 : 0.45
                        Text {
                            textFormat: Text.PlainText
                            text: win.two(ar.modelData.h) + ":" + win.two(ar.modelData.m)
                            color: Theme.text; font.family: Theme.font; font.pixelSize: 36; font.weight: Font.Light
                            font.features: { "tnum": 1 }
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: (ar.modelData.label || Tr.t("Alarm", "Báo thức")) + ", " + win.daysText(ar.modelData.days)
                            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                        }
                    }
                    MacSwitch {
                        anchors.right: delAl.left; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        checked: ar.modelData.on
                        onToggled: v => Clock.updateAlarm(ar.modelData.id, { on: v })
                    }
                    Glyph {
                        id: delAl
                        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        code: 0xF0156; size: 14; color: Theme.textDim
                        opacity: arMa.containsMouse || delAlMa.containsMouse ? 1 : 0
                        MouseArea { id: delAlMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: Clock.removeAlarm(ar.modelData.id) }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: Clock.alarms.length === 0
                    textFormat: Text.PlainText
                    text: Tr.t("No Alarms — press + to add one", "Chưa có báo thức — bấm + để thêm")
                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13
                }
            }

            // ── Bấm giờ ──
            Item {
                anchors.fill: parent
                visible: ShellState.clockTab === "stopwatch"
                property real shown: Clock.swElapsed
                Timer {   // 30 lần/giây cho phần trăm giây chạy mượt khi đang bấm
                    interval: 33; repeat: true
                    running: parent.visible && Clock.swRunning
                    onTriggered: parent.shown = Clock.swBase + (Date.now() - Clock.swStart)
                }
                Connections { target: Clock; function onSwRunningChanged() { parent.shown = Clock.swElapsed } function onSwBaseChanged() { parent.shown = Clock.swElapsed } }
                Text {
                    id: swText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 30
                    textFormat: Text.PlainText
                    text: win.dur(parent.shown, true)
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 64; font.weight: Font.Light
                    font.features: { "tnum": 1 }
                }
                Row {
                    id: swBtns
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: swText.bottom; anchors.topMargin: 18
                    spacing: 180
                    RoundButton2 { text: Clock.swRunning ? Tr.t("Lap", "Vòng") : Tr.t("Reset", "Đặt lại"); tint: Theme.fg(0.14); fg: Theme.text; onClicked: Clock.swLapOrReset() }
                    RoundButton2 { text: Clock.swRunning ? Tr.t("Stop", "Dừng") : Tr.t("Start", "Bắt đầu"); tint: Clock.swRunning ? Qt.rgba(1, 0.27, 0.23, 0.25) : Qt.rgba(0.19, 0.82, 0.35, 0.25); fg: Clock.swRunning ? Theme.red : Theme.green; onClicked: Clock.swToggle() }
                }
                ListView {
                    anchors { top: swBtns.bottom; topMargin: 18; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 24 }
                    clip: true
                    model: Clock.laps
                    delegate: Item {
                        required property real modelData
                        required property int index
                        width: ListView.view.width; height: 32
                        Text { anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText; text: Tr.t("Lap ", "Vòng ") + (Clock.laps.length - parent.index); color: Theme.text; font.family: Theme.font; font.pixelSize: 14 }
                        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText; text: win.dur(parent.modelData, true); color: Theme.text; font.family: Theme.font; font.pixelSize: 14; font.features: { "tnum": 1 } }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.separator }
                    }
                }
            }

            // ── Hẹn giờ ──
            Item {
                anchors.fill: parent
                visible: ShellState.clockTab === "timers"
                Row {
                    id: pick
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 16
                    spacing: 6
                    WheelPicker { id: th; count: 24; label: Tr.t("hours", "giờ") }
                    WheelPicker { id: tm; count: 60; label: Tr.t("min", "phút"); current: 5 }
                    WheelPicker { id: ts; count: 60; label: Tr.t("sec", "giây") }
                }
                RoundButton2 {
                    id: startT
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: pick.bottom; anchors.topMargin: 14
                    text: Tr.t("Start", "Bắt đầu")
                    tint: Qt.rgba(0.19, 0.82, 0.35, 0.25); fg: Theme.green
                    onClicked: {
                        const ms = ((th.current * 60 + tm.current) * 60 + ts.current) * 1000;
                        if (ms > 0) Clock.addTimer(ms, "");
                    }
                }
                ListView {
                    anchors { top: startT.bottom; topMargin: 14; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 16 }
                    clip: true
                    spacing: 6
                    model: Clock.timers
                    delegate: Rectangle {
                        id: tr
                        required property var modelData
                        width: ListView.view.width; height: 56; radius: 10
                        color: Theme.tile
                        Text {
                            x: 14; anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText
                            text: win.dur(Clock.timerLeft(tr.modelData) + 999, false)
                            color: tr.modelData.paused ? Theme.textDim : Theme.orange
                            font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Light; font.features: { "tnum": 1 }
                        }
                        Row {
                            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            RoundButton2 { small: true; text: tr.modelData.paused ? Tr.t("Resume", "Tiếp") : Tr.t("Pause", "Dừng"); tint: Qt.rgba(1, 0.62, 0.04, 0.25); fg: Theme.orange; onClicked: Clock.pauseTimer(tr.modelData.id) }
                            RoundButton2 { small: true; text: Tr.t("Cancel", "Huỷ"); tint: Theme.fg(0.14); fg: Theme.text; onClicked: Clock.removeTimer(tr.modelData.id) }
                        }
                    }
                }
            }
        }

        // ── Bảng chọn thành phố ──
        Rectangle {
            id: cityPicker
            visible: false
            function open() { cityQ.text = ""; visible = true; cityQ.forceActiveFocus() }
            anchors.centerIn: parent
            width: 320; height: 360; radius: 12
            color: Theme.sheetBg
            border.width: 1; border.color: Theme.border
            Rectangle {
                id: cityBox
                x: 12; y: 12; width: parent.width - 24; height: 30; radius: 8
                color: Theme.tile
                TextInput {
                    id: cityQ
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 13
                    Keys.onEscapePressed: cityPicker.visible = false
                    Text { visible: cityQ.text === ""; anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText; text: Tr.t("Search cities", "Tìm thành phố"); color: Theme.textFaint; font: cityQ.font }
                }
            }
            ListView {
                anchors { top: cityBox.bottom; topMargin: 8; bottom: parent.bottom; bottomMargin: 8; left: parent.left; right: parent.right }
                clip: true
                model: win.cityList.filter(c => !Clock.cities.includes(c[0]) && (c[1] + " " + c[2]).toLowerCase().includes(cityQ.text.toLowerCase()))
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width; height: 32
                    color: cpMa.containsMouse ? Theme.accent : "transparent"
                    Text { x: 16; anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText; text: Tr.t(parent.modelData[1], parent.modelData[2]); color: cpMa.containsMouse ? "white" : Theme.text; font.family: Theme.font; font.pixelSize: 13 }
                    MouseArea { id: cpMa; anchors.fill: parent; hoverEnabled: true; onClicked: { Clock.addCity(parent.modelData[0]); cityPicker.visible = false } }
                }
            }
        }

        // ── Bảng thêm / sửa báo thức ──
        Rectangle {
            id: alarmSheet
            visible: false
            property var editing: null
            property var days: []
            function openNew() { editing = null; ah.current = 7; am.current = 0; label.text = ""; days = []; visible = true }
            function openEdit(a) { editing = a; ah.current = a.h; am.current = a.m; label.text = a.label; days = a.days.slice(); visible = true }
            anchors.centerIn: parent
            width: 360; height: 330; radius: 12
            color: Theme.sheetBg
            border.width: 1; border.color: Theme.border
            Column {
                anchors.fill: parent; anchors.margins: 16
                spacing: 12
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6
                    WheelPicker { id: ah; count: 24 }
                    WheelPicker { id: am; count: 60 }
                }
                Rectangle {
                    width: parent.width; height: 30; radius: 8; color: Theme.tile
                    TextInput {
                        id: label
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 13
                        Text { visible: label.text === ""; anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText; text: Tr.t("Label", "Nhãn"); color: Theme.textFaint; font: label.font }
                    }
                }
                Row {   // lặp lại theo thứ
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Repeater {
                        model: [1, 2, 3, 4, 5, 6, 0]
                        delegate: Rectangle {
                            required property int modelData
                            readonly property bool on: alarmSheet.days.includes(modelData)
                            width: 38; height: 28; radius: 6
                            color: on ? Theme.accent : Theme.tile
                            Text {
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: Tr.vi ? ["CN", "T2", "T3", "T4", "T5", "T6", "T7"][parent.modelData] : ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"][parent.modelData]
                                color: parent.on ? "white" : Theme.text; font.family: Theme.font; font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: alarmSheet.days = parent.on ? alarmSheet.days.filter(d => d !== parent.modelData) : alarmSheet.days.concat([parent.modelData])
                            }
                        }
                    }
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    RoundButton2 { small: true; text: Tr.t("Cancel", "Huỷ"); tint: Theme.fg(0.14); fg: Theme.text; onClicked: alarmSheet.visible = false }
                    RoundButton2 {
                        small: true; text: Tr.t("Save", "Lưu"); tint: Theme.accent; fg: "white"
                        onClicked: {
                            if (alarmSheet.editing) Clock.updateAlarm(alarmSheet.editing.id, { h: ah.current, m: am.current, label: label.text, days: alarmSheet.days, on: true });
                            else Clock.addAlarm(ah.current, am.current, label.text, alarmSheet.days);
                            alarmSheet.visible = false;
                        }
                    }
                }
            }
        }
    }

    function daysText(days) {
        if (!days || days.length === 0) return Tr.t("once", "một lần");
        if (days.length === 7) return Tr.t("every day", "mỗi ngày");
        const wk = [1, 2, 3, 4, 5];
        if (days.length === 5 && wk.every(d => days.includes(d))) return Tr.t("weekdays", "ngày thường");
        if (days.length === 2 && days.includes(0) && days.includes(6)) return Tr.t("weekends", "cuối tuần");
        const n = Tr.vi ? ["CN", "T2", "T3", "T4", "T5", "T6", "T7"] : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        return [1, 2, 3, 4, 5, 6, 0].filter(d => days.includes(d)).map(d => n[d]).join(" ");
    }

    // ── Thành phần nhỏ ──
    component SSegmentedLocal: Rectangle {
        id: seg
        property var options: []
        property var value
        signal picked(var value)
        implicitHeight: 24
        implicitWidth: segRow.implicitWidth + 4
        radius: 7
        color: Theme.fg(0.08)
        Row {
            id: segRow
            x: 2; y: 2
            Repeater {
                model: seg.options
                Rectangle {
                    required property var modelData
                    readonly property bool sel: modelData.value === seg.value
                    width: Math.max(80, st.implicitWidth + 22); height: seg.height - 4
                    radius: 5
                    color: sel ? (Theme.dark ? Theme.fg(0.22) : "white") : "transparent"
                    Text { id: st; anchors.centerIn: parent; textFormat: Text.PlainText; text: parent.modelData.label; color: Theme.text; font.family: Theme.font; font.pixelSize: 12 }
                    MouseArea { anchors.fill: parent; onClicked: seg.picked(parent.modelData.value) }
                }
            }
        }
    }
    component RoundButton2: Rectangle {
        id: rb
        property string text: ""
        property color tint: Theme.tile
        property color fg: Theme.text
        property bool small: false
        signal clicked()
        width: small ? Math.max(64, rbT.implicitWidth + 24) : 76
        height: small ? 28 : 76
        radius: small ? 8 : 38
        color: tint
        opacity: rbMa.pressed ? 0.7 : 1
        Text { id: rbT; anchors.centerIn: parent; textFormat: Text.PlainText; text: rb.text; color: rb.fg; font.family: Theme.font; font.pixelSize: rb.small ? 12 : 14; font.weight: Font.DemiBold }
        MouseArea { id: rbMa; anchors.fill: parent; onClicked: rb.clicked() }
    }
    component WheelPicker: Row {
        id: wp
        property int count: 60
        property alias current: tumb.currentIndex
        property string label: ""
        spacing: 4
        Tumbler {
            id: tumb
            model: wp.count
            visibleItemCount: 5
            width: 64; height: 150
            delegate: Text {
                required property int index
                textFormat: Text.PlainText
                text: String(index).padStart(2, "0")
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: Theme.text
                opacity: 1.0 - Math.abs(Tumbler.displacement) / (tumb.visibleItemCount / 2)
                scale: 1.0 - Math.abs(Tumbler.displacement) * 0.08
                font.family: Theme.font; font.pixelSize: 26; font.features: { "tnum": 1 }
            }
            Rectangle {   // vạch chọn ở giữa
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 36; radius: 8
                color: Theme.fg(0.08)
                z: -1
            }
        }
        Text {
            visible: wp.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: wp.label
            color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13
        }
    }
}
