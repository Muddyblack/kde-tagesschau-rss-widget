import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "Data.js" as Data
import "FeedPool.js" as FeedPool

PlasmoidItem {
    id: root

    readonly property string homepageUrl: "https://www.tagesschau.de/api2u/homepage"
    readonly property string yahooUrl: "https://query1.finance.yahoo.com"
    readonly property string defaultSymbols: "^GDAXI,^DJI,^IXIC,EURUSD=X,BTC-USD,ETH-USD"

    // The theme's own green and red, nudged until small text is readable on
    // light (4.5:1) as well as on dark backgrounds.
    readonly property bool lightTheme: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light
    readonly property color upColor: lightTheme ? Qt.darker(Kirigami.Theme.positiveTextColor, 1.5) : Qt.lighter(Kirigami.Theme.positiveTextColor, 1.1)
    readonly property color downColor: lightTheme ? Qt.darker(Kirigami.Theme.negativeTextColor, 1.2) : Qt.lighter(Kirigami.Theme.negativeTextColor, 1.2)

    // ── Feeds ────────────────────────────────────────────────────────────
    readonly property var feedList: {
        try {
            const feeds = JSON.parse(Plasmoid.configuration.feedsJson);
            if (Array.isArray(feeds) && feeds.length > 0)
                return feeds;
        } catch (e) {}
        return [
            {
                "name": "Tagesschau",
                "type": "json-tagesschau",
                "url": root.homepageUrl
            }
        ];
    }
    readonly property int currentFeedIndex: {
        const index = Plasmoid.configuration.currentFeedIndex;
        return index >= 0 && index < feedList.length ? index : 0;
    }
    readonly property var feed: feedList[currentFeedIndex]
    readonly property bool isFinance: feed.type === "finance"
    readonly property bool isTagesschau: feed.type === "json-tagesschau"
    readonly property var watchlist: isFinance ? Data.splitSymbols(feed.symbols || defaultSymbols) : []

    // ── State ────────────────────────────────────────────────────────────
    property var newsStories: []
    property bool hasEilmeldung: false
    property string latestEilmeldungTitle: ""
    property string errorMsg: ""
    property string lastUpdate: ""
    property bool isLoading: false

    // symbol -> quote for everything seen so far. Kept while the popup is
    // closed, so reopening shows the last prices instead of a spinner.
    property var quotes: ({})
    property double now: Date.now() / 1000

    // Section or search result shown instead of the front page
    property string ressort: ""
    property string newsQuery: ""
    property var sideStories: []
    property string sideError: ""
    property bool sideLoading: false
    property var sideRequest: null

    readonly property bool onFrontPage: !isTagesschau || (ressort === "" && newsQuery === "")
    readonly property var stories: {
        if (!onFrontPage)
            return sideStories;
        if (newsQuery === "")
            return newsStories;
        const needle = newsQuery.toLowerCase();
        return newsStories.filter(s => (s.title + " " + s.teaser).toLowerCase().indexOf(needle) >= 0);
    }

    toolTipMainText: feed.name
    toolTipSubText: {
        const lines = [];
        if (hasEilmeldung && latestEilmeldungTitle)
            lines.push(i18n("Breaking: %1", latestEilmeldungTitle));
        else if (!isFinance && newsStories.length > 0)
            lines.push(newsStories[0].title);
        if (panelQuote)
            lines.push(panelQuote.name + "  " + price(panelQuote.price, panelQuote) + "  " + Data.formatChange(panelQuote.change, Qt.locale()));
        if (errorMsg)
            lines.push(errorMsg);
        else if (lastUpdate)
            lines.push(i18n("Updated %1", lastUpdate));
        return lines.join("\n");
    }

    function price(value: real, quote: var): string {
        return Data.formatPrice(value, quote, Qt.locale());
    }

    function feedIcon(entry: var): string {
        if (entry.icon && entry.icon.trim() !== "")
            return entry.icon.trim();
        if (entry.type === "json-tagesschau")
            return Qt.resolvedUrl("../icons/tagesschau-monochrome.svg").toString();
        return entry.type === "finance" ? "office-chart-line" : "news-subscribe";
    }

    // Own artwork keeps its colors, themed icons follow the text color.
    function feedIconIsMask(entry: var): bool {
        const icon = feedIcon(entry);
        return icon.indexOf("tagesschau-monochrome.svg") >= 0 || !/^(file:|\/)/.test(icon);
    }

    function openUrl(url: string) {
        if (/^https?:\/\//.test(url))
            Qt.openUrlExternally(url);
    }

    // ── Editing feeds and the watchlist ──────────────────────────────────
    function saveFeeds(feeds: var, index: int) {
        Plasmoid.configuration.feedsJson = JSON.stringify(feeds);
        Plasmoid.configuration.currentFeedIndex = Math.max(0, Math.min(index, feeds.length - 1));
    }

    function selectFeed(index: int) {
        Plasmoid.configuration.currentFeedIndex = index;
    }

    function addFeed(entry: var) {
        saveFeeds(feedList.concat([entry]), feedList.length);
    }

    function removeFeed(index: int) {
        if (feedList.length < 2)
            return;
        saveFeeds(feedList.filter((entry, i) => i !== index), index < currentFeedIndex ? currentFeedIndex - 1 : currentFeedIndex);
    }

    function saveWatchlist(symbols: var) {
        if (!isFinance)
            return;
        const feeds = feedList.slice();
        feeds[currentFeedIndex] = Object.assign({}, feed, {
            "symbols": symbols.join(",")
        });
        saveFeeds(feeds, currentFeedIndex);
    }

    function toggleWatched(symbol: string) {
        if (watchlist.indexOf(symbol) < 0)
            saveWatchlist(watchlist.concat([symbol]));
        else if (watchlist.length > 1)
            saveWatchlist(watchlist.filter(s => s !== symbol));
    }

    function moveToTop(symbol: string) {
        saveWatchlist([symbol].concat(watchlist.filter(s => s !== symbol)));
    }

    // ── Notifications ────────────────────────────────────────────────────
    readonly property var ipoWatchList: ["Anthropic", "SpaceX", "OpenAI", "Stripe", "Klarna", "Starlink"]

    // Running notify-send commands and the article a click on them opens
    property var openOnClick: ({})

    PlasmaCommandSource {
        id: notificationSource
        onNewData: (source, data) => {
            const url = root.openOnClick[source];
            delete root.openOnClick[source];
            if (url && (data.stdout || "").trim() === "default")
                root.openUrl(url);
        }
    }

    // True the first time a key is seen; remembered across restarts.
    function claimNotification(key: string): bool {
        let list = [];
        try {
            list = JSON.parse(Plasmoid.configuration.notifiedAlertsJson || "[]");
        } catch (e) {}
        if (!Array.isArray(list))
            list = [];
        if (FeedPool.claimed(key) || list.indexOf(key) >= 0)
            return false;
        list.push(key);
        Plasmoid.configuration.notifiedAlertsJson = JSON.stringify(list.slice(-300));
        return true;
    }

    // `topic` ends up next to the app name: "Tagesschau · Breaking news"
    function notify(topic: string, title: string, text: string, url: string, urgent: bool) {
        const icon = Qt.resolvedUrl("../icons/org.muddyblack.tagesschauWidget.svg").toString().replace("file://", "");
        const words = ["notify-send", "-a", feed.name + " · " + topic, "-i", decodeURIComponent(icon), "-u", urgent ? "critical" : "normal"];
        if (url)
            words.push("-A", "default=" + i18n("Open article"));
        // Only the body may contain markup, so only the body is escaped.
        words.push("--", title, Data.escapeHtml(text));
        const command = words.map(Data.shellQuote).join(" ");
        openOnClick[command] = url;
        notificationSource.connectSource(command);
    }

    // Keyed by story, so that an edited headline does not notify again
    function alertBreaking(story: var) {
        if (claimNotification("eil:" + story.id))
            notify(i18n("Breaking news"), story.title, story.teaser, story.url, true);
    }

    function alertIpos(stories: var) {
        const hits = stories.filter(story => {
            const company = Data.ipoCompany(story.title + " " + story.teaser, ipoWatchList);
            return company !== "" && claimNotification("ipo-" + company + ":" + story.id);
        });
        if (hits.length === 1)
            notify(i18n("IPO watch"), hits[0].title, hits[0].teaser, hits[0].url, false);
        else if (hits.length > 1)
            notify(i18n("IPO watch"), i18np("%1 new headline", "%1 new headlines", hits.length), hits.map(story => story.title).join("\n"), "", false);
    }

    // ── Loading ──────────────────────────────────────────────────────────
    property bool ready: false
    property string subscription: ""
    property var feedOwner: null
    property var requests: []
    readonly property bool popupVisible: root.expanded || Plasmoid.formFactor === PlasmaCore.Types.Planar
    readonly property string feedKey: {
        if (!ready || (isFinance && !popupVisible))
            return "";
        return JSON.stringify([feed.type, feed.url, isFinance ? watchlist : ""]);
    }
    // Tells a real feed change from the popup closing or a watchlist edit
    property string shownFeed: ""

    Component.onCompleted: ready = true
    Component.onDestruction: FeedPool.unsubscribe(root)
    onFeedKeyChanged: {
        const identity = feed.type + " " + feed.url + " " + currentFeedIndex;
        if (identity !== shownFeed) {
            shownFeed = identity;
            newsStories = [];
            hasEilmeldung = false;
            latestEilmeldungTitle = "";
            lastUpdate = "";
            ressort = "";
            newsQuery = "";
        }
        errorMsg = "";
        FeedPool.subscribe(root, feedKey);
    }

    function get(url: string, done: var, failed: var): var {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url);
        xhr.setRequestHeader("User-Agent", "Mozilla/5.0 (X11; Linux x86_64)");
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let result;
            try {
                if (xhr.status !== 200)
                    throw new Error(xhr.status ? i18n("Server error %1", xhr.status) : i18n("No connection"));
                result = done.parse(xhr.responseText);
            } catch (e) {
                console.warn(url + ": " + e);
                failed(xhr.status === 200 ? i18n("Unexpected answer from the server") : e.message);
                return;
            }
            done.use(result);
        };
        xhr.send();
        return xhr;
    }

    function drop(xhr: var) {
        if (!xhr)
            return;
        xhr.onreadystatechange = function () {};
        xhr.abort();
    }

    function cancelRequests() {
        requests.forEach(drop);
        requests = [];
        isLoading = false;
    }

    function copyFeed(owner) {
        isLoading = owner.isLoading;
        errorMsg = owner.errorMsg;
        hasEilmeldung = owner.hasEilmeldung;
        latestEilmeldungTitle = owner.latestEilmeldungTitle;
        newsStories = owner.newsStories;
        mergeQuotes(owner.watchlist.map(symbol => owner.quotes[symbol]).filter(quote => quote));
        lastUpdate = owner.lastUpdate;
    }

    function mergeQuotes(list: var) {
        if (list.length === 0)
            return;
        const next = Object.assign({}, quotes);
        for (const quote of list)
            next[quote.symbol] = quote;
        quotes = next;
        now = Date.now() / 1000;
    }

    function finishRefresh(error: string) {
        requests = [];
        isLoading = false;
        errorMsg = error;
        if (!error)
            lastUpdate = Qt.locale().toString(new Date(), "HH:mm");
        FeedPool.publish(root);
    }

    function refresh() {
        if (!feedOwner)
            return;
        if (feedOwner !== root)
            return feedOwner.refresh();
        if (isLoading)
            return;
        isLoading = true;
        FeedPool.publish(root);
        if (isFinance)
            fetchWatchlist();
        else
            fetchNews();
    }

    function refreshAll() {
        refresh();
        if (!onFrontPage)
            fetchSide();
    }

    function fetchNews() {
        const url = feed.url + (feed.url.indexOf("?") >= 0 ? "&" : "?") + "_nocache=" + Date.now();
        requests = [get(url, {
                "parse": isTagesschau ? Data.parseTagesschau : Data.parseFeed,
                "use": stories => {
                    const breaking = stories.find(story => story.breaking);
                    if (breaking)
                        alertBreaking(breaking);
                    alertIpos(stories);
                    hasEilmeldung = !!breaking;
                    latestEilmeldungTitle = breaking ? breaking.title : "";
                    // Breaking news first, otherwise the editors' order
                    newsStories = stories.filter(s => s.breaking).concat(stories.filter(s => !s.breaking));
                    finishRefresh("");
                }
            }, finishRefresh)];
    }

    function chartUrl(symbol: string, range: string, interval: string): string {
        return yahooUrl + "/v8/finance/chart/" + encodeURIComponent(symbol) + "?range=" + range + "&interval=" + interval;
    }

    function fetchWatchlist() {
        const loaded = [];
        let open = watchlist.length;
        let problem = "";
        const finish = () => {
            if (--open > 0)
                return;
            mergeQuotes(loaded);
            // One unknown symbol is no reason to call the whole list broken.
            finishRefresh(loaded.length === 0 ? problem : "");
        };
        requests = watchlist.map(symbol => get(chartUrl(symbol, "1d", "5m"), {
                "parse": Data.parseChart,
                "use": quote => {
                    loaded.push(quote);
                    finish();
                }
            }, error => {
                problem = error;
                finish();
            }));
    }

    // A single symbol outside the current list: search hits, movers, the panel
    function fetchQuote(symbol: string) {
        get(chartUrl(symbol, "1d", "5m"), {
            "parse": Data.parseChart,
            "use": quote => mergeQuotes([quote])
        }, () => {});
    }

    // ── Sections and search ──────────────────────────────────────────────
    onRessortChanged: fetchSide()
    onNewsQueryChanged: fetchSide()

    function fetchSide() {
        drop(sideRequest);
        sideRequest = null;
        sideStories = [];
        sideError = "";
        // Not via onFrontPage, which may lag behind in the change handlers
        sideLoading = isTagesschau && (ressort !== "" || newsQuery !== "");
        if (!sideLoading)
            return;
        const url = newsQuery !== "" ? "https://www.tagesschau.de/api2u/search/?pageSize=20&resultPage=0&searchText=" + encodeURIComponent(newsQuery) : "https://www.tagesschau.de/api2u/news/?ressort=" + ressort;
        sideRequest = get(url, {
            "parse": Data.parseTagesschau,
            "use": stories => {
                sideStories = stories;
                sideLoading = false;
            }
        }, error => {
            sideError = error;
            sideLoading = false;
        });
    }

    Timer {
        interval: root.isFinance ? 60000 : 300000
        running: root.feedOwner === root
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // ── Price in the panel ───────────────────────────────────────────────
    readonly property string panelSymbol: Plasmoid.configuration.panelSymbol
    readonly property var panelQuote: panelSymbol !== "" ? quotes[panelSymbol] : undefined

    function togglePanelSymbol(symbol: string) {
        Plasmoid.configuration.panelSymbol = symbol === panelSymbol ? "" : symbol;
    }

    Timer {
        interval: 120000
        running: root.ready && root.panelSymbol !== "" && Plasmoid.formFactor !== PlasmaCore.Types.Planar
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetchQuote(root.panelSymbol)
    }
    onPanelSymbolChanged: {
        if (panelSymbol !== "" && !panelQuote)
            fetchQuote(panelSymbol);
    }

    Plasmoid.icon: "org.muddyblack.tagesschauWidget"
    Plasmoid.status: hasEilmeldung ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: root.refreshAll()
        }
    ]

    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation
    compactRepresentation: CompactRepresentation {
        widget: root
    }
    fullRepresentation: FullRepresentation {
        widget: root
    }
}
