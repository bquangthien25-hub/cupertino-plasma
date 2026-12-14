import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import qs
import qs.services

// Widget Chứng khoán: giá và % thay đổi trong ngày (scripts/stocks.py, Yahoo Finance), 15 phút/lần.
// Nhỏ: một mã lớn + biểu đồ; vừa: danh sách mã. Đổi mã: chuột phải → Sửa mã…
WidgetCard {
    id: root
    pad: 14
    property var cfg: ({})
    signal dataEdited(var cfg)
    readonly property var symbols: cfg.symbols || ["AAPL", "^GSPC", "BTC-USD"]
    property var quotes: []

    Process {
        id: proc
        command: [SysInfo.scripts + "/stocks.py"].concat(root.symbols)
        stdout: StdioCollector { onStreamFinished: { try { root.quotes = JSON.parse(text) } catch (e) {} } }
    }
    Timer { interval: 15 * 60 * 1000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: proc.running = true }
    onSymbolsChanged: proc.running = true

    function fmt(v) { return v >= 1000 ? v.toLocaleString(Qt.locale("en_US"), "f", 0) : v.toFixed(2) }
    function color(q) { return q.change >= 0 ? Theme.green : Theme.red }

    // Biểu đồ đường nhỏ
    component Spark: Shape {
        id: sp
        property var pts: []
        property color stroke: Theme.green
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: sp.stroke
            strokeWidth: 1.6
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathPolyline {
                path: {
                    const p = sp.pts;
                    if (!p || p.length < 2) return [];
                    const lo = Math.min(...p), hi = Math.max(...p), span = hi - lo || 1;
                    return p.map((v, i) => Qt.point(i / (p.length - 1) * sp.width, sp.height - (v - lo) / span * sp.height));
                }
            }
        }
    }

    // Nhỏ: mã đầu tiên
    Item {
        anchors.fill: parent
        visible: root.size === "small" && root.quotes.length > 0
        readonly property var q: root.quotes[0] || ({ sym: "", name: "", price: 0, change: 0, pct: 0, spark: [] })
        Text { id: s1; textFormat: Text.PlainText; text: parent.q.sym; color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold }
        Text {
            anchors.top: s1.bottom
            width: parent.width; elide: Text.ElideRight
            textFormat: Text.PlainText; text: parent.q.name; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
        }
        Spark { x: 0; y: 46; width: parent.width; height: 44; pts: parent.q.spark; stroke: root.color(parent.q) }
        Text {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 18
            textFormat: Text.PlainText; text: root.fmt(parent.q.price); color: Theme.text
            font.family: Theme.font; font.pixelSize: 18; font.weight: Font.DemiBold
        }
        Text {
            anchors.bottom: parent.bottom
            textFormat: Text.PlainText
            text: (parent.q.change >= 0 ? "+" : "") + parent.q.pct.toFixed(2) + "%"
            color: root.color(parent.q)
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
        }
    }
    // Vừa: danh sách
    Column {
        anchors.fill: parent
        visible: root.size !== "small"
        spacing: 2
        Repeater {
            model: root.quotes.slice(0, root.size === "large" ? 7 : 3)
            delegate: Item {
                id: r
                required property var modelData
                width: parent.width
                height: root.size === "large" ? 42 : 44
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.38
                    Text { textFormat: Text.PlainText; text: r.modelData.sym; color: Theme.text; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold }
                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: r.modelData.name; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                }
                Spark { x: parent.width * 0.4; width: parent.width * 0.27; height: 24; anchors.verticalCenter: parent.verticalCenter; pts: r.modelData.spark; stroke: root.color(r.modelData) }
                Column {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    Text { anchors.right: parent.right; textFormat: Text.PlainText; text: root.fmt(r.modelData.price); color: Theme.text; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Rectangle {
                        anchors.right: parent.right
                        width: pctT.implicitWidth + 10; height: 17; radius: 4
                        color: root.color(r.modelData)
                        Text {
                            id: pctT
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: (r.modelData.change >= 0 ? "+" : "") + r.modelData.pct.toFixed(2) + "%"
                            color: "white"; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
    Text {
        anchors.centerIn: parent
        visible: root.quotes.length === 0
        textFormat: Text.PlainText
        text: Tr.t("Stocks", "Chứng khoán")
        color: Theme.textDim
        font.family: Theme.font; font.pixelSize: 13
    }
}
