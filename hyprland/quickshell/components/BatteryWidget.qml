import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import qs
import qs.services

// Widget Pin kiểu macOS: vòng tròn % cho pin máy và thiết bị Bluetooth (chuột, tai nghe…).
// Máy không có pin nào (máy bàn, không có thiết bị): ẩn.
WidgetCard {
    id: root
    pad: 12
    readonly property var devices: {
        const out = [];
        for (const d of UPower.devices.values) {
            if (!d.isPresent && !d.isLaptopBattery) continue;
            if (d.type === UPowerDeviceType.LinePower) continue;
            if (d.isLaptopBattery) out.unshift(d); else out.push(d);
        }
        // Gộp nhiều pin laptop thành một (displayDevice) nếu có
        const laptops = out.filter(d => d.isLaptopBattery);
        const rest = out.filter(d => !d.isLaptopBattery);
        const main = laptops.length > 0 && UPower.displayDevice && UPower.displayDevice.isPresent ? [UPower.displayDevice] : [];
        return main.concat(rest).slice(0, 4);
    }
    visible: devices.length > 0

    function pct(d) { return Math.round(d.percentage > 1 ? d.percentage : d.percentage * 100) }
    function glyphFor(d) {
        if (d === UPower.displayDevice || d.isLaptopBattery) return 0xF0322;          // laptop
        switch (d.type) {
        case UPowerDeviceType.Mouse: return 0xF037D;
        case UPowerDeviceType.Keyboard: return 0xF030C;
        case UPowerDeviceType.Headset:
        case UPowerDeviceType.Headphones: return 0xF02CB;
        case UPowerDeviceType.Phone: return 0xF011C;
        case UPowerDeviceType.Tablet: return 0xF04F7;
        case UPowerDeviceType.GamingInput: return 0xF0EB5;
        default: return 0xF0079;
        }
    }

    Grid {
        anchors.centerIn: parent
        columns: 2
        spacing: 14
        Repeater {
            model: root.devices
            Column {
                id: cell
                required property var modelData
                readonly property int p: root.pct(modelData)
                readonly property bool charging: modelData.state === UPowerDeviceState.Charging
                                                 || modelData.state === UPowerDeviceState.FullyCharged
                readonly property color ring: p <= 20 && !charging ? Theme.red : Theme.green
                spacing: 3
                Item {
                    width: 52; height: 52
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: Theme.fg(0.14); strokeWidth: 5; fillColor: "transparent"
                            PathAngleArc { centerX: 26; centerY: 26; radiusX: 23; radiusY: 23; startAngle: 0; sweepAngle: 360 }
                        }
                        ShapePath {
                            strokeColor: cell.ring; strokeWidth: 5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: 26; centerY: 26; radiusX: 23; radiusY: 23; startAngle: -90; sweepAngle: 3.6 * cell.p }
                        }
                    }
                    Glyph { anchors.centerIn: parent; code: root.glyphFor(cell.modelData); size: 19 }
                    Glyph {   // tia sét khi đang sạc
                        visible: cell.charging
                        anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top; anchors.topMargin: -2
                        code: 0xF140B; size: 11; color: Theme.green
                    }
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: cell.p + "%"
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                }
            }
        }
    }
}
