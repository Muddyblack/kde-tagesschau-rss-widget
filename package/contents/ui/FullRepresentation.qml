pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmaExtras.Representation {
    id: full

    required property var widget
    // Room for a list and its detail side by side
    readonly property bool wide: width >= Kirigami.Units.gridUnit * 42
    property bool searching: false
    property bool addingFeed: false

    Layout.minimumWidth: Kirigami.Units.gridUnit * 20
    Layout.minimumHeight: Kirigami.Units.gridUnit * 22
    Layout.preferredWidth: Kirigami.Units.gridUnit * 26
    Layout.preferredHeight: Kirigami.Units.gridUnit * 38

    collapseMarginsHint: true
    focus: true

    function closeSearch() {
        searching = false;
        searchField.clear();
        widget.newsQuery = "";
    }

    function openSearch() {
        addingFeed = false;
        searching = true;
        searchField.forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (event.matches(StandardKey.Find)) {
            openSearch();
            event.accepted = true;
        } else if (event.matches(StandardKey.Refresh)) {
            widget.refreshAll();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape && (searching || addingFeed)) {
            closeSearch();
            addingFeed = false;
            event.accepted = true;
        }
    }

    Connections {
        target: full.widget
        function onCurrentFeedIndexChanged() {
            full.closeSearch();
            full.addingFeed = false;
        }
    }

    header: PlasmaExtras.PlasmoidHeading {
        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                spacing: 0

                FeedTabs {
                    widget: full.widget
                    adding: full.addingFeed
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onAddRequested: {
                        full.closeSearch();
                        full.addingFeed = !full.addingFeed;
                    }
                    onFeedActivated: full.addingFeed = false
                }

                HeaderButton {
                    icon.name: "search"
                    text: full.widget.isFinance ? i18n("Find stocks, funds and crypto") : i18n("Search news")
                    checkable: true
                    checked: full.searching
                    onClicked: checked ? full.openSearch() : full.closeSearch()
                }
                HeaderButton {
                    icon.name: "view-refresh"
                    text: full.widget.lastUpdate ? i18n("Refresh (updated %1)", full.widget.lastUpdate) : i18n("Refresh")
                    enabled: !full.widget.isLoading
                    onClicked: full.widget.refreshAll()
                }
                HeaderButton {
                    icon.name: "configure"
                    text: i18n("Configure…")
                    onClicked: Plasmoid.internalAction("configure").trigger()
                }
            }

            PlasmaExtras.SearchField {
                id: searchField
                visible: full.searching
                Layout.fillWidth: true
                placeholderText: full.widget.isFinance ? i18n("Name or symbol, e.g. Siemens or BTC") : i18n("Search news")
                onTextChanged: searchDelay.restart()
                onAccepted: {
                    searchDelay.stop();
                    searchDelay.triggered();
                }
                Keys.onEscapePressed: full.closeSearch()

                Timer {
                    id: searchDelay
                    interval: 350
                    onTriggered: {
                        if (!full.widget.isFinance)
                            full.widget.newsQuery = searchField.text.trim();
                    }
                }
            }
        }
    }

    contentItem: Item {
        Loader {
            anchors.fill: parent
            active: !full.widget.isFinance && full.widget.popupVisible
            visible: active && !full.addingFeed
            sourceComponent: NewsView {
                widget: full.widget
                wide: full.wide
            }
        }
        Loader {
            anchors.fill: parent
            active: full.widget.isFinance && full.widget.popupVisible
            visible: active && !full.addingFeed
            sourceComponent: MarketsView {
                widget: full.widget
                wide: full.wide
                query: full.searching ? searchField.text.trim() : ""
                onSearchRequested: full.openSearch()
                onSearchFinished: full.closeSearch()
            }
        }
        Loader {
            anchors.fill: parent
            active: full.addingFeed
            sourceComponent: AddFeedPage {
                widget: full.widget
                onFinished: full.addingFeed = false
            }
        }
    }
}
