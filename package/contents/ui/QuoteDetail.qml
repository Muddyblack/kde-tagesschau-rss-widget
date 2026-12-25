pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "Data.js" as Data

ColumnLayout {
    id: detail

    required property var widget
    property string symbol: ""
    property bool showNews: false
    property real chartHeight: Kirigami.Units.gridUnit * 9

    property string range: "1d"
    property var history: null
    property bool loading: false
    property bool failed: false
    property var request: null
    property var headlines: []
    property var newsRequest: null

    readonly property var quote: widget.quotes[symbol] || null
    // Today comes with every refresh, longer ranges are loaded on demand.
    readonly property var series: range === "1d" ? quote : history
    readonly property real change: series && quote && series.previous ? (quote.price - series.previous) / series.previous * 100 : NaN
    readonly property color trend: change < 0 ? widget.downColor : widget.upColor
    readonly property bool tradedToday: !!quote && new Date(quote.time * 1000).toDateString() === new Date(widget.now * 1000).toDateString()
    readonly property bool watched: widget.watchlist.indexOf(symbol) >= 0

    readonly property var intervals: ({
            "5d": "15m",
            "1mo": "1h",
            "6mo": "1d",
            "ytd": "1d",
            "1y": "1d",
            "5y": "1wk",
            "max": "1mo"
        })

    spacing: Kirigami.Units.smallSpacing

    function loadHistory() {
        widget.drop(request);
        request = null;
        history = null;
        failed = false;
        loading = range !== "1d" && symbol !== "";
        if (!loading)
            return;
        request = widget.get(widget.chartUrl(symbol, range, intervals[range]), {
            "parse": Data.parseChart,
            "use": result => {
                detail.history = result;
                detail.loading = false;
            }
        }, () => {
            detail.failed = true;
            detail.loading = false;
        });
    }

    function loadNews() {
        widget.drop(newsRequest);
        newsRequest = null;
        headlines = [];
        if (!showNews || symbol === "")
            return;
        newsRequest = widget.get(widget.yahooUrl + "/v1/finance/search?quotesCount=0&newsCount=8&q=" + encodeURIComponent(symbol), {
            "parse": Data.parseSymbolNews,
            "use": result => detail.headlines = result
        }, () => {});
    }

    onSymbolChanged: {
        loadHistory();
        loadNews();
    }
    onRangeChanged: loadHistory()
    onShowNewsChanged: loadNews()
    Component.onDestruction: {
        widget.drop(request);
        widget.drop(newsRequest);
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: detail.quote ? detail.quote.name : Data.displayName(detail.symbol, "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                font.weight: Font.DemiBold
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                text: {
                    if (!detail.quote)
                        return detail.symbol;
                    const open = Data.isOpen(detail.quote, detail.widget.now);
                    const time = new Date(detail.quote.time * 1000);
                    const when = Qt.locale().toString(time, detail.tradedToday ? "HH:mm" : "ddd HH:mm");
                    return detail.symbol + " · " + detail.quote.exchange + " · " + (open ? i18n("Open, %1", when) : i18n("Closed, %1", when));
                }
            }
        }
        HeaderButton {
            icon.name: detail.watched ? "starred-symbolic" : "non-starred-symbolic"
            text: detail.watched ? i18n("Remove from watchlist") : i18n("Add to watchlist")
            enabled: !detail.watched || detail.widget.watchlist.length > 1
            onClicked: detail.widget.toggleWatched(detail.symbol)
        }
        HeaderButton {
            icon.name: "window-pin"
            text: checked ? i18n("Hide from panel") : i18n("Show in panel")
            checkable: true
            checked: detail.widget.panelSymbol === detail.symbol
            onClicked: detail.widget.togglePanelSymbol(detail.symbol)
        }
        HeaderButton {
            icon.name: "open-link-symbolic"
            text: i18n("Open on Yahoo Finance")
            onClicked: detail.widget.openUrl("https://finance.yahoo.com/quote/" + encodeURIComponent(detail.symbol))
        }
    }

    RowLayout {
        spacing: Kirigami.Units.largeSpacing

        PlasmaComponents.Label {
            id: bigPrice
            text: detail.quote ? detail.widget.price(detail.quote.price, detail.quote) : "–"
            textFormat: Text.PlainText
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2.2
            font.weight: Font.Bold
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignBaseline
            text: Data.formatChange(detail.change, Qt.locale())
            textFormat: Text.PlainText
            color: detail.trend
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
            font.weight: Font.DemiBold
        }
        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignBaseline
            visible: !isNaN(detail.change)
            opacity: 0.75
            text: ({
                    "1d": detail.tradedToday ? i18n("today") : i18n("last trading day"),
                    "5d": i18n("5 days"),
                    "1mo": i18n("1 month"),
                    "6mo": i18n("6 months"),
                    "ytd": i18n("this year"),
                    "1y": i18n("1 year"),
                    "5y": i18n("5 years"),
                    "max": i18n("all time")
                })[detail.range]
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: detail.chartHeight

        PriceChart {
            anchors.fill: parent
            series: detail.series
            range: detail.range
            color: detail.trend
        }
        PlasmaComponents.BusyIndicator {
            anchors.centerIn: parent
            visible: detail.loading || (detail.range === "1d" && !detail.quote && detail.widget.isLoading)
        }
        PlasmaComponents.Label {
            anchors.centerIn: parent
            visible: !detail.loading && (detail.failed || (!!detail.series && detail.series.points.length < 2))
            text: detail.failed ? i18n("The chart could not be loaded.") : i18n("No trades in this period yet.")
            opacity: 0.75
        }
    }

    Chips {
        Layout.fillWidth: true
        stretch: true
        value: detail.range
        options: [
            {
                "id": "1d",
                "name": i18n("1D")
            },
            {
                "id": "5d",
                "name": i18n("5D")
            },
            {
                "id": "1mo",
                "name": i18n("1M")
            },
            {
                "id": "6mo",
                "name": i18n("6M")
            },
            {
                "id": "ytd",
                "name": i18n("YTD")
            },
            {
                "id": "1y",
                "name": i18n("1Y")
            },
            {
                "id": "5y",
                "name": i18n("5Y")
            },
            {
                "id": "max",
                "name": i18n("Max")
            }
        ]
        onPicked: id => detail.range = id
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.gridUnit
        visible: !!detail.quote

        RangeBar {
            title: i18n("Day range")
            quote: detail.quote
            low: detail.quote ? detail.quote.dayLow || 0 : 0
            high: detail.quote ? detail.quote.dayHigh || 0 : 0
        }
        RangeBar {
            title: i18n("52 weeks")
            quote: detail.quote
            low: detail.quote ? detail.quote.yearLow || 0 : 0
            high: detail.quote ? detail.quote.yearHigh || 0 : 0
        }
    }

    PlasmaComponents.Label {
        visible: detail.showNews && detail.headlines.length > 0
        Layout.topMargin: Kirigami.Units.largeSpacing
        text: i18n("In the news")
        font.weight: Font.DemiBold
    }
    ListView {
        visible: detail.showNews
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: detail.headlines

        delegate: T.AbstractButton {
            id: headline
            required property var modelData
            width: ListView.view.width
            implicitHeight: contentItem.implicitHeight + Kirigami.Units.largeSpacing
            topPadding: Kirigami.Units.smallSpacing
            hoverEnabled: true
            text: modelData.title
            onClicked: detail.widget.openUrl(modelData.url)

            contentItem: ColumnLayout {
                spacing: 0
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: headline.text
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.underline: headline.hovered || headline.visualFocus
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: headline.modelData.publisher + " · " + new Date(headline.modelData.date).toLocaleDateString(Qt.locale(), Locale.ShortFormat)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
            }
        }
    }
}
