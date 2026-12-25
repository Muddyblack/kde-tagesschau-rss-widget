pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// One-of-many choice: [{ id, name }]. Stretches to the full width when the
// entries fit, scrolls when they do not.
ListView {
    id: chips

    required property var options
    property string value: ""
    property bool stretch: false
    signal picked(string id)

    implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.5)
    orientation: ListView.Horizontal
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    spacing: Kirigami.Units.smallSpacing
    model: options

    WheelHandler {
        enabled: chips.contentWidth > chips.width
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = event.angleDelta.x || event.angleDelta.y;
            chips.contentX = Math.max(0, Math.min(chips.contentWidth - chips.width, chips.contentX - delta / 2));
        }
    }

    delegate: T.AbstractButton {
        id: chip

        required property var modelData
        readonly property bool current: modelData.id === chips.value

        text: modelData.name
        height: chips.height
        width: chips.stretch ? (chips.width - chips.spacing * (chips.count - 1)) / chips.count : implicitWidth
        implicitWidth: label.implicitWidth + Kirigami.Units.largeSpacing * 2
        hoverEnabled: true
        Accessible.role: Accessible.RadioButton
        Accessible.checked: current
        onClicked: chips.picked(modelData.id)

        contentItem: PlasmaComponents.Label {
            id: label
            text: chip.text
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            font.weight: chip.current ? Font.DemiBold : Font.Normal
            opacity: chip.current || chip.hovered ? 1 : 0.75
        }
        background: Rectangle {
            radius: 6
            color: chip.current ? Qt.alpha(Kirigami.Theme.highlightColor, 0.28) : Qt.alpha(Kirigami.Theme.textColor, chip.hovered ? 0.1 : 0)
            border.width: chip.visualFocus ? 1 : 0
            border.color: Kirigami.Theme.focusColor
        }
    }
}
