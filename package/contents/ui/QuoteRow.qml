pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "Data.js" as Data

T.AbstractButton {
    id: item

    required property int index
    required property var widget
    property var row: null
    property bool selected: false
    property bool showAdd: false
    property bool ownRow: false

    readonly property string symbol: row ? row.symbol : ""
    readonly property bool priced: !!row && row.price > 0
    readonly property bool watched: widget.watchlist.indexOf(symbol) >= 0
    readonly property color trend: priced && row.change < 0 ? widget.downColor : widget.upColor

    width: ListView.view ? ListView.view.width : 0
    implicitHeight: Math.max(Kirigami.Units.gridUnit * 2.6, contentItem.implicitHeight + Kirigami.Units.smallSpacing * 2)
    leftPadding: Kirigami.Units.largeSpacing * 2
    rightPadding: Kirigami.Units.largeSpacing * 2
    hoverEnabled: true
    text: row ? row.name : ""
    Accessible.description: priced ? priceLabel.text + " " + changeLabel.text : ""
    Keys.onReturnPressed: clicked()

    background: Rectangle {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        radius: 6
        color: item.selected ? Qt.alpha(Kirigami.Theme.highlightColor, 0.2) : Qt.alpha(Kirigami.Theme.textColor, item.hovered || item.activeFocus ? 0.07 : 0)
    }

    contentItem: RowLayout {
        spacing: Kirigami.Units.largeSpacing

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: item.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.weight: Font.DemiBold
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: item.row && item.row.exchange ? item.symbol + " · " + item.row.exchange : item.symbol
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }
        }

        Sparkline {
            visible: !item.showAdd
            Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.4
            points: item.row && item.row.points ? item.row.points : []
            reference: item.row && item.row.previous ? item.row.previous : 0
            color: item.trend
        }

        ColumnLayout {
            visible: !item.showAdd
            Layout.preferredWidth: Kirigami.Units.gridUnit * 5
            Layout.fillWidth: false
            spacing: 0

            PlasmaComponents.Label {
                id: priceLabel
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: item.priced ? item.widget.price(item.row.price, item.row) : "–"
                textFormat: Text.PlainText
                font.weight: Font.DemiBold
            }
            PlasmaComponents.Label {
                id: changeLabel
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: item.priced ? Data.formatChange(item.row.change, Qt.locale()) : ""
                textFormat: Text.PlainText
                font: Kirigami.Theme.smallFont
                color: item.trend
            }
        }

        HeaderButton {
            visible: item.showAdd
            icon.name: item.watched ? "checkmark" : "list-add"
            text: item.watched ? i18n("Remove from watchlist") : i18n("Add to watchlist")
            onClicked: item.widget.toggleWatched(item.symbol)
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: menu.popup()
    }

    PlasmaComponents.Menu {
        id: menu
        PlasmaComponents.MenuItem {
            text: item.watched ? i18n("Remove from watchlist") : i18n("Add to watchlist")
            icon.name: item.watched ? "edit-delete-remove" : "list-add"
            enabled: !item.watched || item.widget.watchlist.length > 1
            onTriggered: item.widget.toggleWatched(item.symbol)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Move to top")
            icon.name: "go-top"
            enabled: item.ownRow && item.widget.watchlist[0] !== item.symbol
            onTriggered: item.widget.moveToTop(item.symbol)
        }
        PlasmaComponents.MenuItem {
            text: item.widget.panelSymbol === item.symbol ? i18n("Hide from panel") : i18n("Show in panel")
            icon.name: "window-pin"
            onTriggered: item.widget.togglePanelSymbol(item.symbol)
        }
        PlasmaComponents.MenuItem {
            text: i18n("Open on Yahoo Finance")
            icon.name: "open-link-symbolic"
            onTriggered: item.widget.openUrl("https://finance.yahoo.com/quote/" + encodeURIComponent(item.symbol))
        }
    }
}
