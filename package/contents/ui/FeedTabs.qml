pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Feed switcher. Scrolls sideways once there are more feeds than room.
ListView {
    id: tabs

    required property var widget
    property bool adding: false
    signal addRequested
    signal feedActivated

    implicitHeight: Kirigami.Units.gridUnit * 2
    orientation: ListView.Horizontal
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    spacing: Kirigami.Units.smallSpacing
    model: widget.feedList
    currentIndex: widget.currentFeedIndex
    highlightMoveDuration: Kirigami.Units.shortDuration
    highlightFollowsCurrentItem: false

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = event.angleDelta.x || event.angleDelta.y;
            tabs.contentX = Math.max(0, Math.min(tabs.contentWidth - tabs.width, tabs.contentX - delta / 2));
        }
    }

    delegate: T.AbstractButton {
        id: tab

        required property var modelData
        required property int index
        readonly property bool current: index === tabs.currentIndex && !tabs.adding

        height: tabs.height
        implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
        leftPadding: Kirigami.Units.largeSpacing
        rightPadding: Kirigami.Units.largeSpacing
        bottomPadding: Kirigami.Units.smallSpacing
        text: modelData.name
        hoverEnabled: true
        Accessible.role: Accessible.PageTab
        onClicked: {
            tabs.feedActivated();
            tabs.widget.selectFeed(index);
        }

        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing
            opacity: tab.current || tab.hovered || tab.visualFocus ? 1 : 0.7

            Kirigami.Icon {
                source: tabs.widget.feedIcon(tab.modelData)
                isMask: tabs.widget.feedIconIsMask(tab.modelData)
                color: Kirigami.Theme.textColor
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
            }
            PlasmaComponents.Label {
                text: tab.text
                textFormat: Text.PlainText
                font.weight: tab.current ? Font.DemiBold : Font.Normal
            }
        }

        background: Item {
            Rectangle {
                anchors.fill: parent
                anchors.bottomMargin: Kirigami.Units.smallSpacing
                radius: 6
                color: Kirigami.Theme.textColor
                opacity: tab.hovered || tab.visualFocus ? 0.08 : 0
            }
            Rectangle {
                visible: tab.current
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - Kirigami.Units.largeSpacing * 2
                height: 3
                radius: 1.5
                color: Kirigami.Theme.highlightColor
            }
        }

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: menu.popup()
        }

        PlasmaComponents.Menu {
            id: menu
            PlasmaComponents.MenuItem {
                text: i18n("Remove “%1”", tab.modelData.name)
                icon.name: "edit-delete-remove"
                enabled: tabs.count > 1
                onClicked: tabs.widget.removeFeed(tab.index)
            }
        }
    }

    footer: Item {
        implicitWidth: addButton.implicitWidth + Kirigami.Units.smallSpacing
        height: tabs.height

        HeaderButton {
            id: addButton
            anchors.centerIn: parent
            icon.name: "list-add"
            text: i18n("Add a feed or watchlist")
            checked: tabs.adding
            onClicked: tabs.addRequested()
        }
    }
}
