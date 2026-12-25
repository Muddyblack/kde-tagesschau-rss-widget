import QtQuick
import QtTest
import "../package/contents/ui/Data.js" as Data

TestCase {
    name: "Data"

    readonly property var german: Qt.locale("de_DE")

    function chart(extra) {
        return JSON.stringify({
            "chart": {
                "result": [
                    {
                        "meta": Object.assign({
                            "symbol": "SAP.DE",
                            "longName": "SAP SE",
                            "currency": "EUR",
                            "instrumentType": "EQUITY",
                            "regularMarketPrice": 110,
                            "chartPreviousClose": 100,
                            "currentTradingPeriod": {
                                "regular": {
                                    "start": 1000,
                                    "end": 2000
                                }
                            }
                        }, extra),
                        "timestamp": [1000, 1300, 1600],
                        "indicators": {
                            "quote": [
                                {
                                    "close": [101, null, 110]
                                }
                            ]
                        }
                    }
                ]
            }
        });
    }

    function test_chart() {
        const quote = Data.parseChart(chart({}));
        compare(quote.name, "SAP");
        compare(quote.change, 10);
        compare(quote.points, [101, 110]);
        compare(quote.times, [1000, 1600]);
        verify(Data.isOpen(quote, 1500));
        verify(!Data.isOpen(quote, 2000));
    }

    function test_chartWithoutTrades() {
        const data = JSON.parse(chart({}));
        delete data.chart.result[0].timestamp;
        data.chart.result[0].indicators = {
            "quote": [
                {}
            ]
        };
        const quote = Data.parseChart(JSON.stringify(data));
        compare(quote.points.length, 0);
        compare(quote.price, 110);
    }

    function test_names_data() {
        return [
            {
                "symbol": "^GDAXI",
                "name": "DAX    P",
                "result": "DAX"
            },
            {
                "symbol": "EURUSD=X",
                "name": "EUR/USD",
                "result": "EUR / USD"
            },
            {
                "symbol": "BTC-USD",
                "name": "Bitcoin USD",
                "result": "Bitcoin"
            },
            {
                "symbol": "AAPL",
                "name": "Apple Inc.",
                "result": "Apple"
            },
            {
                "symbol": "SIE.DE",
                "name": "Siemens Aktiengesellschaft",
                "result": "Siemens"
            },
            {
                "symbol": "XYZ",
                "name": "",
                "result": "XYZ"
            }
        ];
    }
    function test_names(row) {
        compare(Data.displayName(row.symbol, row.name), row.result);
    }

    function test_prices() {
        compare(Data.formatPrice(1234.5, {
            "kind": "EQUITY",
            "currency": "EUR"
        }, german), "1.234,50\u00a0€");
        compare(Data.formatPrice(26305.62, {
            "kind": "INDEX",
            "currency": "EUR"
        }, german), "26.305,62");
        compare(Data.formatPrice(1.0716, {
            "kind": "CURRENCY",
            "currency": "USD"
        }, german), "1,0716");
        compare(Data.formatPrice(0, null, german), "–");
        verify(Data.formatChange(-1.234, german).indexOf("▼") === 0);
        verify(Data.formatChange(1.234, german).indexOf("1,23") > 0);
        verify(Data.formatChange(0.001, german).indexOf("■") === 0);
        compare(Data.formatChange(NaN, german), "");
    }

    function test_axis() {
        compare(Data.ticks(98, 131, 3), [100, 120]);
        compare(Data.ticks(5, 5, 3), []);
        compare(Data.digitsFor(200), 0);
        compare(Data.digitsFor(2.5), 1);
        compare(Data.digitsFor(0.00025), 5);
        // 08:00 to 16:30 UTC shown at UTC+1
        compare(Data.hourTicks(8 * 3600, 16.5 * 3600, 5, 3600).map(t => t / 3600 + 1), [10, 12, 14, 16]);
        compare(Data.hourTicks(0, 86400, 5, 0).length, 5);
    }

    function test_symbols() {
        compare(Data.splitSymbols(" ^GDAXI, ,BTC-USD,^GDAXI "), ["^GDAXI", "BTC-USD"]);
        compare(Data.splitSymbols(undefined), []);
    }

    function test_tagesschau() {
        const stories = Data.parseTagesschau(JSON.stringify({
            "news": [
                {
                    "type": "story",
                    "sophoraId": "a",
                    "title": "Titel &amp; mehr",
                    "breakingNews": true,
                    "content": [
                        {
                            "type": "text",
                            "value": "<strong>Vorspann.</strong>"
                        },
                        {
                            "type": "text",
                            "value": "Mit <a href=\"https://www.tagesschau.de/api2u/inland/x-100.json\" type=\"intern\">Link</a><img src=\"file:///etc/passwd\">."
                        },
                        {
                            "type": "headline",
                            "value": "<h2>Zwischentitel</h2>"
                        },
                        {
                            "type": "audio"
                        }
                    ]
                },
                {
                    "type": "webview",
                    "title": "ignored"
                }
            ]
        }));
        compare(stories.length, 1);
        compare(stories[0].title, "Titel & mehr");
        compare(stories[0].teaser, "Vorspann.");
        verify(stories[0].breaking);
        compare(stories[0].blocks, [
            {
                "kind": "lead",
                "text": "Vorspann."
            },
            {
                "kind": "text",
                "text": "Mit <a href=\"https://www.tagesschau.de/inland/x-100.html\">Link</a>."
            },
            {
                "kind": "headline",
                "text": "Zwischentitel"
            }
        ]);
    }

    function test_markupDropsScriptLinks() {
        compare(Data.safeMarkup("<a href=\"javascript:x\">a</a><script>b"), "<a>a</a>b");
    }

    function test_rss() {
        const stories = Data.parseFeed("<rss><channel><title>Feed</title><item><title><![CDATA[A & B]]></title><link>https://example.org/1?a=1&amp;b=2</link>" + "<description>&lt;p&gt;Text &amp;amp; mehr&lt;/p&gt;</description><pubDate>Thu, 24 Dec 2026 10:00:00 +0100</pubDate><media:thumbnail url=\"https://example.org/1.jpg\"/></item></channel></rss>");
        compare(stories.length, 1);
        compare(stories[0].title, "A & B");
        compare(stories[0].url, "https://example.org/1?a=1&b=2");
        compare(stories[0].teaser, "Text & mehr");
        compare(stories[0].thumb, "https://example.org/1.jpg");
    }

    function test_atom() {
        const stories = Data.parseFeed("<feed><entry><title type=\"text\">Titel</title><link href=\"https://example.org/a\"/><updated>2026-12-24T10:00:00Z</updated><summary>Kurz</summary><content type=\"html\"><![CDATA[<img src=\"https://example.org/b.jpg\">]]></content></entry></feed>");
        compare(stories[0].url, "https://example.org/a");
        compare(stories[0].teaser, "Kurz");
        compare(stories[0].image, "https://example.org/b.jpg");
        compare(stories[0].date, "2026-12-24T10:00:00Z");
    }

    function test_ipoCompany() {
        const watch = ["SpaceX", "Stripe"];
        compare(Data.ipoCompany("SpaceX plant IPO-Termin", watch), "SpaceX");
        compare(Data.ipoCompany("Stripe geht an die Börse", watch), "Stripe");
        compare(Data.ipoCompany("SpaceX-Trümmer nahe Tripolis", watch), "");
        compare(Data.ipoCompany("Börsengang einer Bank", watch), "");
    }

    function test_shellQuote() {
        compare(Data.shellQuote("a'b $(id) `id`"), "'a'\\''b $(id) `id`'");
    }
}
