pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import "Data.js" as Data

// The selected symbol with its chart, above (narrow) or beside (wide) a list:
// the watchlist, today's movers, or search results.
Item {
    id: view

    required property var widget
    required property bool wide
    property string query: ""
    signal searchRequested
    signal searchFinished

    property string picked: ""
    readonly property string symbol: picked || (widget.watchlist.length > 0 ? widget.watchlist[0] : "")
    property string tab: "watchlist"
    property string sort: "own"

    readonly property bool searching: query !== ""
    readonly property bool ownList: !searching && tab === "watchlist"
    property var movers: []
    property var results: []
    property bool listLoading: false
    property string listError: ""
    property var listRequest: null
    property var sparkRequest: null

    // Rows: { symbol, name, exchange } with prices looked up in widget.quotes
    readonly property var rows: {
        if (searching)
            return results;
        if (tab !== "watchlist")
            return movers;
        const list = widget.watchlist.map(symbol => widget.quotes[symbol] || {
                "symbol": symbol,
                "name": Data.displayName(symbol, ""),
                "exchange": ""
            });
        if (sort === "change")
            list.sort((a, b) => (b.change ?? -Infinity) - (a.change ?? -Infinity));
        else if (sort === "name")
            list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }

    function pick(symbol: string) {
        picked = symbol;
        if (!widget.quotes[symbol] || widget.quotes[symbol].points.length === 0)
            widget.fetchQuote(symbol);
    }

    function dropList() {
        widget.drop(listRequest);
        widget.drop(sparkRequest);
        listRequest = null;
        sparkRequest = null;
        listError = "";
    }

    // Asks tab and query directly: bindings on them, such as ownList, may not
    // be updated yet while their change handlers run.
    function fetchList() {
        dropList();
        listLoading = query !== "" || tab !== "watchlist";
        if (!listLoading)
            return;
        const failed = error => {
            listError = error;
            listLoading = false;
        };
        if (query !== "") {
            listRequest = widget.get(widget.yahooUrl + "/v1/finance/search?quotesCount=12&newsCount=0&q=" + encodeURIComponent(query), {
                "parse": Data.parseSymbolSearch,
                "use": found => {
                    view.results = found;
                    view.listLoading = false;
                }
            }, failed);
            return;
        }
        movers = [];
        listRequest = widget.get(widget.yahooUrl + "/v1/finance/screener/predefined/saved?count=20&scrIds=" + tab, {
            "parse": Data.parseMovers,
            "use": found => {
                view.movers = found;
                view.listLoading = false;
                if (found.length === 0)
                    return;
                const symbols = found.map(quote => encodeURIComponent(quote.symbol)).join(",");
                view.sparkRequest = view.widget.get(view.widget.yahooUrl + "/v8/finance/spark?range=1d&interval=15m&symbols=" + symbols, {
                    "parse": Data.parseSpark,
                    "use": sparks => view.movers = view.movers.map(quote => Object.assign({}, quote, {
                                "points": sparks[quote.symbol] || []
                            }))
                }, () => {});
            }
        }, failed);
    }

    onTabChanged: fetchList()
    onQueryChanged: {
        dropList();
        listLoading = query !== "";
        if (query !== "") {
            searchDelay.restart();
            return;
        }
        results = [];
        searchDelay.stop();
        if (movers.length === 0)
            fetchList();
    }
    Component.onDestruction: dropList()

    Timer {
        id: searchDelay
        interval: 300
        onTriggered: view.fetchList()
    }

    Connections {
        target: view.widget
        function onShownFeedChanged() {
            view.picked = "";
        }
    }

    GridLayout {
        anchors.fill: parent
        columns: view.wide ? 3 : 1
        columnSpacing: 0
        rowSpacing: 0

        QuoteDetail {
            id: detail
            Layout.row: 0
            Layout.column: view.wide ? 2 : 0
            Layout.fillWidth: true
            Layout.fillHeight: view.wide
            Layout.margins: Kirigami.Units.largeSpacing * 2
            Layout.topMargin: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.largeSpacing
            // Search results need the room more than the chart does.
            visible: view.wide || !view.searching
            widget: view.widget
            symbol: view.symbol
            showNews: view.wide
            chartHeight: Math.max(Kirigami.Units.gridUnit * 6, Math.min(Kirigami.Units.gridUnit * (view.wide ? 16 : 10), view.height * (view.wide ? 0.42 : 0.25)))
        }

        Kirigami.Separator {
            Layout.row: view.wide ? 0 : 1
            Layout.column: view.wide ? 1 : 0
            Layout.fillWidth: !view.wide
            Layout.fillHeight: view.wide
            visible: detail.visible
        }

        ColumnLayout {
            Layout.row: view.wide ? 0 : 2
            Layout.column: 0
            Layout.fillWidth: !view.wide
            Layout.preferredWidth: view.wide ? Math.round(view.width * 0.42) : -1
            Layout.fillHeight: true
            spacing: 0

            RowLayout {
                visible: !view.searching
                Layout.fillWidth: true
                Layout.margins: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.smallSpacing

                Chips {
                    Layout.fillWidth: true
                    value: view.tab
                    options: [
                        {
                            "id": "watchlist",
                            "name": i18n("Watchlist")
                        },
                        {
                            "id": "day_gainers",
                            "name": i18n("US gainers")
                        },
                        {
                            "id": "day_losers",
                            "name": i18n("US losers")
                        },
                        {
                            "id": "most_actives",
                            "name": i18n("Most active")
                        }
                    ]
                    onPicked: id => view.tab = id
                }
                HeaderButton {
                    id: sortButton
                    visible: view.ownList
                    icon.name: "view-sort"
                    text: i18n("Sort watchlist")
                    onClicked: sortMenu.popup(sortButton, 0, sortButton.height)

                    PlasmaComponents.Menu {
                        id: sortMenu
                        PlasmaComponents.MenuItem {
                            text: i18n("My order")
                            checkable: true
                            checked: view.sort === "own"
                            onTriggered: view.sort = "own"
                        }
                        PlasmaComponents.MenuItem {
                            text: i18n("Best performers first")
                            checkable: true
                            checked: view.sort === "change"
                            onTriggered: view.sort = "change"
                        }
                        PlasmaComponents.MenuItem {
                            text: i18n("Name")
                            checkable: true
                            checked: view.sort === "name"
                            onTriggered: view.sort = "name"
                        }
                    }
                }
            }

            StaleNotice {
                message: view.ownList ? view.widget.errorMsg : ""
                lastUpdate: view.widget.lastUpdate
                onRetry: view.widget.refresh()
            }

            PlasmaComponents.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

                ListView {
                    id: list

                    // By count, not by content: a refresh then updates prices in
                    // place and leaves scroll position and focus alone.
                    model: view.rows.length
                    clip: true
                    activeFocusOnTab: true
                    keyNavigationEnabled: true
                    boundsBehavior: Flickable.StopAtBounds
                    topMargin: view.searching ? Kirigami.Units.largeSpacing : 0
                    bottomMargin: Kirigami.Units.largeSpacing

                    delegate: QuoteRow {
                        widget: view.widget
                        row: view.rows[index] || null
                        selected: !!row && row.symbol === view.symbol && !view.searching
                        showAdd: view.searching
                        ownRow: view.ownList
                        onClicked: {
                            view.pick(row.symbol);
                            if (view.searching)
                                view.searchFinished();
                        }
                    }

                    footer: PlasmaComponents.ToolButton {
                        visible: view.ownList
                        height: visible ? implicitHeight : 0
                        x: Kirigami.Units.largeSpacing
                        icon.name: "list-add"
                        text: i18n("Add a symbol")
                        onClicked: view.searchRequested()
                    }

                    PlasmaExtras.PlaceholderMessage {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.gridUnit * 4
                        visible: list.count === 0 && !view.listLoading
                        iconName: view.listError ? "network-disconnect" : "search"
                        text: view.listError || i18n("Nothing found")
                        explanation: view.searching && !view.listError ? i18n("Try the company name or its ticker symbol.") : ""
                    }
                    PlasmaComponents.BusyIndicator {
                        anchors.centerIn: parent
                        visible: list.count === 0 && view.listLoading
                    }
                }
            }
        }
    }
}
