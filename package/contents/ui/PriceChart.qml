pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "Data.js" as Data

// Price over time with the starting price as reference line. Move the pointer
// (or use the arrow keys) to read single values.
Item {
    id: chart

    // A Data.parseChart() result
    property var series: null
    property string range: "1d"
    property color color: "gray"

    readonly property var points: series ? series.points : []
    readonly property var times: series ? series.times : []
    readonly property real reference: series ? series.previous : 0
    // A trading day keeps its full width, so a half-finished day looks like it.
    readonly property bool byTime: range === "1d" && !!series && series.closes > series.opens && times.length > 0 && times[0] >= series.opens - 60 && times[times.length - 1] <= series.closes + 60

    readonly property real dataLow: Math.min(reference || Infinity, ...points)
    readonly property real dataHigh: Math.max(reference || -Infinity, ...points)
    readonly property real pad: (dataHigh - dataLow) * 0.06 || Math.abs(dataHigh) * 0.01 || 1
    readonly property real low: dataLow - pad
    readonly property real high: dataHigh + pad
    readonly property var yTicks: points.length > 1 ? Data.ticks(low, high, 3) : []
    readonly property int tickDigits: yTicks.length > 1 ? Data.digitsFor(yTicks[1] - yTicks[0]) : 2

    property int hovered: -1
    readonly property int shown: hovered >= 0 && hovered < points.length ? hovered : -1

    activeFocusOnTab: true
    Accessible.role: Accessible.Chart
    Accessible.name: series ? i18n("Price chart, %1", series.name) : ""
    Keys.onLeftPressed: hovered = Math.max(0, (hovered < 0 ? points.length : hovered) - 1)
    Keys.onRightPressed: hovered = Math.min(points.length - 1, hovered + 1)
    onSeriesChanged: hovered = -1
    onActiveFocusChanged: if (!activeFocus)
        hovered = -1

    function xOf(index: int): real {
        if (byTime && series)
            return plot.width * Math.max(0, Math.min(1, (times[index] - series.opens) / (series.closes - series.opens)));
        return points.length > 1 ? plot.width * index / (points.length - 1) : 0;
    }

    function yOf(value: real): real {
        return plot.height * (1 - (value - low) / (high - low));
    }

    function nearest(x: real): int {
        if (!byTime)
            return Math.max(0, Math.min(points.length - 1, Math.round(x / plot.width * (points.length - 1))));
        let best = 0;
        for (let i = 1; i < points.length; ++i)
            if (Math.abs(xOf(i) - x) < Math.abs(xOf(best) - x))
                best = i;
        return best;
    }

    function timeLabel(seconds: real, detailed: bool): string {
        const date = new Date(seconds * 1000);
        const locale = Qt.locale();
        if (range === "1d")
            return locale.toString(date, "HH:mm");
        if (range === "5d")
            return locale.toString(date, detailed ? "ddd HH:mm" : "ddd");
        if (range === "5y" || range === "max")
            return locale.toString(date, detailed ? "MMM yyyy" : "yyyy");
        if (detailed)
            return date.toLocaleDateString(locale, Locale.ShortFormat);
        return locale.toString(date, range === "1y" ? "MMM yy" : "d MMM");
    }

    // [{ x, text }], evenly spread and without repeats
    readonly property var xTicks: {
        if (points.length < 2 || plot.width <= 0)
            return [];
        const spread = !series ? 0 : series.closes - series.opens;
        if (byTime && series)
            return Data.hourTicks(series.opens, series.closes, 5, -new Date(series.opens * 1000).getTimezoneOffset() * 60).map(seconds => ({
                        "x": plot.width * (seconds - series.opens) / spread,
                        "text": timeLabel(seconds, false)
                    }));
        const out = [];
        for (const part of [0.125, 0.375, 0.625, 0.875]) {
            const text = timeLabel(times[Math.round(part * (points.length - 1))], false);
            if (out.every(tick => tick.text !== text))
                out.push({
                    "x": plot.width * part,
                    "text": text
                });
        }
        return out;
    }

    TextMetrics {
        id: widest
        font: Kirigami.Theme.smallFont
        text: chart.yTicks.map(value => Data.formatNumber(value, chart.tickDigits, Qt.locale())).reduce((a, b) => b.length > a.length ? b : a, "")
    }

    Item {
        id: plot
        anchors.fill: parent
        anchors.rightMargin: Math.ceil(widest.advanceWidth) + Kirigami.Units.smallSpacing * 2
        anchors.bottomMargin: Math.ceil(widest.height) + Kirigami.Units.smallSpacing
        visible: chart.points.length > 1

        Repeater {
            model: chart.yTicks

            Rectangle {
                id: gridLine
                required property real modelData
                y: Math.round(chart.yOf(modelData))
                width: plot.width
                height: 1
                color: Qt.alpha(Kirigami.Theme.textColor, 0.1)

                PlasmaComponents.Label {
                    anchors.left: parent.right
                    anchors.leftMargin: Kirigami.Units.smallSpacing * 2
                    anchors.verticalCenter: parent.verticalCenter
                    text: Data.formatNumber(gridLine.modelData, chart.tickDigits, Qt.locale())
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
            }
        }

        Repeater {
            model: chart.xTicks

            PlasmaComponents.Label {
                required property var modelData
                x: Math.max(0, Math.min(plot.width - width, modelData.x - width / 2))
                y: plot.height + Kirigami.Units.smallSpacing
                text: modelData.text
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    y2: plot.height
                    GradientStop {
                        position: 0
                        color: Qt.alpha(chart.color, 0.26)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(chart.color, 0)
                    }
                }
                PathPolyline {
                    path: chart.points.length > 1 ? [Qt.point(chart.xOf(0), plot.height)].concat(chart.points.map((value, i) => Qt.point(chart.xOf(i), chart.yOf(value))), [Qt.point(chart.xOf(chart.points.length - 1), plot.height)]) : []
                }
            }
            ShapePath {
                strokeWidth: 2
                strokeColor: chart.color
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathPolyline {
                    path: chart.points.map((value, i) => Qt.point(chart.xOf(i), chart.yOf(value)))
                }
            }
        }

        // Previous close, dashed
        Row {
            y: Math.round(chart.yOf(chart.reference))
            width: plot.width
            clip: true
            spacing: 4
            visible: chart.reference > 0

            Repeater {
                model: Math.ceil(plot.width / 8)
                Rectangle {
                    width: 4
                    height: 1
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.45)
                }
            }
        }

        Rectangle {
            visible: chart.shown >= 0
            x: chart.shown >= 0 ? Math.round(chart.xOf(chart.shown)) : 0
            width: 1
            height: plot.height
            color: Qt.alpha(Kirigami.Theme.textColor, 0.5)
        }
        Rectangle {
            visible: chart.shown >= 0
            x: chart.shown >= 0 ? chart.xOf(chart.shown) - width / 2 : 0
            y: chart.shown >= 0 ? chart.yOf(chart.points[chart.shown]) - height / 2 : 0
            width: 10
            height: 10
            radius: 5
            color: chart.color
            border.width: 2
            border.color: Kirigami.Theme.backgroundColor
        }

        Rectangle {
            visible: chart.shown >= 0
            x: chart.shown >= 0 ? Math.max(0, Math.min(plot.width - width, chart.xOf(chart.shown) - width / 2)) : 0
            // Out of the way of the line
            y: chart.shown >= 0 && chart.yOf(chart.points[chart.shown]) < plot.height / 2 ? plot.height - height : 0
            width: readout.implicitWidth + Kirigami.Units.largeSpacing * 2
            height: readout.implicitHeight + Kirigami.Units.smallSpacing * 2
            radius: 6
            color: Kirigami.Theme.backgroundColor
            border.width: 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)

            Row {
                id: readout
                anchors.centerIn: parent
                spacing: Kirigami.Units.largeSpacing

                PlasmaComponents.Label {
                    text: chart.shown >= 0 ? Data.formatPrice(chart.points[chart.shown], chart.series, Qt.locale()) : ""
                    font.weight: Font.DemiBold
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
                PlasmaComponents.Label {
                    text: chart.shown >= 0 ? chart.timeLabel(chart.times[chart.shown], true) : ""
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: mouse => chart.hovered = chart.nearest(mouse.x)
            onExited: chart.hovered = -1
        }
    }
}
