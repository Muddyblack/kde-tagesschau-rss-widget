import QtQuick
import QtQuick.Shapes

Item {
    id: spark

    property var points: []
    // Drawn as a thin line, the previous close for prices
    property real reference: 0
    property color color: "gray"

    readonly property real low: Math.min(reference || Infinity, ...points)
    readonly property real high: Math.max(reference || -Infinity, ...points)

    function yOf(value: real): real {
        return high > low ? 1 + (height - 2) * (1 - (value - low) / (high - low)) : height / 2;
    }

    Rectangle {
        visible: spark.reference > 0 && spark.points.length > 1
        y: Math.round(spark.yOf(spark.reference))
        width: parent.width
        height: 1
        color: Qt.alpha(spark.color, 0.35)
    }
    // Inside an Item so that the line does not feed back into the layout
    Shape {
        anchors.fill: parent
        visible: spark.points.length > 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 1.5
            strokeColor: spark.color
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: spark.points.map((value, i) => Qt.point(i * spark.width / (spark.points.length - 1), spark.yOf(value)))
            }
        }
    }
}
