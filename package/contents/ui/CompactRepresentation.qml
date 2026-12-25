import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "Data.js" as Data

MouseArea {
    id: compact

    required property var widget
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property var quote: vertical ? undefined : widget.panelQuote
    readonly property real iconSize: Math.min(Kirigami.Units.iconSizes.medium, vertical ? width : height)

    Layout.minimumWidth: vertical ? 0 : row.implicitWidth
    Layout.preferredWidth: Layout.minimumWidth
    Layout.minimumHeight: vertical ? width : 0

    hoverEnabled: true
    activeFocusOnTab: true
    onClicked: widget.expanded = !widget.expanded
    Keys.onReturnPressed: widget.expanded = !widget.expanded
    Keys.onSpacePressed: widget.expanded = !widget.expanded
    Accessible.role: Accessible.Button
    Accessible.name: Plasmoid.title
    Accessible.onPressAction: widget.expanded = !widget.expanded

    RowLayout {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: Kirigami.Units.smallSpacing

        Item {
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
            Layout.alignment: Qt.AlignCenter

            Kirigami.Icon {
                anchors.fill: parent
                source: compact.widget.feedIcon(compact.widget.feed)
                isMask: compact.widget.feedIconIsMask(compact.widget.feed)
                color: compact.widget.hasEilmeldung ? compact.widget.downColor : Kirigami.Theme.textColor
                active: compact.containsMouse
            }

            Rectangle {
                visible: compact.widget.hasEilmeldung
                anchors.right: parent.right
                anchors.top: parent.top
                width: Math.round(parent.width * 0.36)
                height: width
                radius: width / 2
                color: compact.widget.downColor
                border.width: 1
                border.color: Kirigami.Theme.backgroundColor

                SequentialAnimation on opacity {
                    running: compact.widget.hasEilmeldung && Kirigami.Units.longDuration > 1
                    loops: Animation.Infinite
                    NumberAnimation {
                        to: 0.25
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }

        // Two short lines where the panel has room for them, else one
        GridLayout {
            readonly property bool stacked: compact.height >= Kirigami.Units.gridUnit * 2

            visible: !!compact.quote
            columns: stacked ? 1 : 2
            rowSpacing: 0
            columnSpacing: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                text: compact.quote ? compact.widget.price(compact.quote.price, compact.quote) : ""
                textFormat: Text.PlainText
                font: Kirigami.Theme.smallFont
            }
            PlasmaComponents.Label {
                text: compact.quote ? Data.formatChange(compact.quote.change, Qt.locale()) : ""
                textFormat: Text.PlainText
                font: Kirigami.Theme.smallFont
                color: compact.quote && compact.quote.change < 0 ? compact.widget.downColor : compact.widget.upColor
            }
        }
    }
}
