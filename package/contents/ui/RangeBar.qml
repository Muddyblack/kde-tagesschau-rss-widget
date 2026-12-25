import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Where the current price sits between a low and a high
ColumnLayout {
    id: bar

    property string title: ""
    property var quote: null
    property real low: 0
    property real high: 0
    readonly property real position: quote && high > low ? Math.max(0, Math.min(1, (quote.price - low) / (high - low))) : 0.5

    visible: high > low
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    spacing: Math.round(Kirigami.Units.smallSpacing / 2)

    function short(value: real): string {
        const digits = quote && quote.kind === "CURRENCY" ? 4 : value >= 1000 ? 0 : 2;
        return Number(value).toLocaleString(Qt.locale(), "f", digits);
    }

    PlasmaComponents.Label {
        text: bar.title
        font: Kirigami.Theme.smallFont
        opacity: 0.75
    }
    Item {
        Layout.fillWidth: true
        implicitHeight: 10

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
        }
        Rectangle {
            x: bar.position * (parent.width - width)
            width: 10
            height: 10
            radius: 5
            color: Kirigami.Theme.textColor
            border.width: 2
            border.color: Kirigami.Theme.backgroundColor
        }
    }
    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents.Label {
            text: bar.short(bar.low)
            font: Kirigami.Theme.smallFont
        }
        Item {
            Layout.fillWidth: true
        }
        PlasmaComponents.Label {
            text: bar.short(bar.high)
            font: Kirigami.Theme.smallFont
        }
    }
}
