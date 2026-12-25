.pragma library

// Pure parsing and formatting. Nothing in here touches the network or QML
// state, so tests/tst_data.qml can cover it with plain strings.

const NAMES = {
    "^GDAXI": "DAX", "^MDAXI": "MDAX", "^STOXX50E": "Euro Stoxx 50", "^DJI": "Dow Jones",
    "^IXIC": "NASDAQ", "^NDX": "NASDAQ 100", "^GSPC": "S&P 500", "^FTSE": "FTSE 100", "^N225": "Nikkei 225",
    "GC=F": "Gold", "SI=F": "Silver", "BZ=F": "Brent", "CL=F": "WTI", "TSM": "TSMC", "AMD": "AMD"
};
const SIGNS = { EUR: "€", USD: "$", GBP: "£", JPY: "¥", GBp: "p" };

function displayName(symbol, name) {
    if (NAMES[symbol])
        return NAMES[symbol];
    if (/^[A-Z]{6}=X$/.test(symbol))
        return symbol.slice(0, 3) + " / " + symbol.slice(3, 6);
    let text = (name || symbol).replace(/\s+/g, " ").trim();
    if (/-[A-Z]{3}$/.test(symbol))
        return text.replace(/ [A-Z]{3}$/, "");
    const legal = /,? (Incorporated|Inc\.?|Corporation|Corp\.?|Company|Limited|Ltd\.?|plc|AG|SE|N\.V\.|S\.A\.|Aktiengesellschaft|Holding)$/i;
    while (legal.test(text))
        text = text.replace(legal, "");
    return text;
}

// Yahoo's internal codes for "no real exchange" say nothing to a reader.
function exchangeName(name) {
    return ["CCY", "CCC", "DJI", "SNP"].indexOf(name) >= 0 ? "" : name || "";
}

function splitSymbols(text) {
    const seen = [];
    for (const part of (text || "").split(",")) {
        const symbol = part.trim();
        if (symbol && seen.indexOf(symbol) < 0)
            seen.push(symbol);
    }
    return seen;
}

// ── Markets ────────────────────────────────────────────────────────────────

function parseChart(text) {
    const result = JSON.parse(text).chart.result[0];
    const meta = result.meta;
    const bars = (result.indicators.quote || [{}])[0];
    const stamps = result.timestamp || [];
    const closes = bars.close || [];
    const times = [];
    const points = [];
    for (let i = 0; i < stamps.length; ++i) {
        if (closes[i] === null || closes[i] === undefined)
            continue;
        times.push(stamps[i]);
        points.push(closes[i]);
    }
    const session = (meta.currentTradingPeriod || {}).regular || {};
    const price = meta.regularMarketPrice;
    const previous = meta.chartPreviousClose || points[0] || price;
    return {
        symbol: meta.symbol,
        name: displayName(meta.symbol, meta.longName || meta.shortName),
        kind: meta.instrumentType || "",
        exchange: exchangeName(meta.fullExchangeName || meta.exchangeName),
        currency: meta.currency || "",
        price: price,
        previous: previous,
        change: previous ? (price - previous) / previous * 100 : 0,
        dayLow: meta.regularMarketDayLow || 0,
        dayHigh: meta.regularMarketDayHigh || 0,
        yearLow: meta.fiftyTwoWeekLow || 0,
        yearHigh: meta.fiftyTwoWeekHigh || 0,
        volume: meta.regularMarketVolume || 0,
        time: meta.regularMarketTime || 0,
        opens: session.start || 0,
        closes: session.end || 0,
        times: times,
        points: points
    };
}

function parseMovers(text) {
    return JSON.parse(text).finance.result[0].quotes.map(q => ({
        symbol: q.symbol,
        name: displayName(q.symbol, q.longName || q.shortName),
        kind: q.quoteType || "",
        exchange: exchangeName(q.fullExchangeName),
        currency: q.currency || "",
        price: q.regularMarketPrice,
        previous: q.regularMarketPreviousClose,
        change: q.regularMarketChangePercent,
        points: []
    }));
}

// symbol -> closing prices, for the sparklines of a whole list at once
function parseSpark(text) {
    const data = JSON.parse(text);
    const out = {};
    for (const symbol in data)
        out[symbol] = (data[symbol].close || []).filter(value => value !== null);
    return out;
}

function parseSymbolSearch(text) {
    return (JSON.parse(text).quotes || []).filter(q => q.symbol && q.isYahooFinance !== false).map(q => ({
        symbol: q.symbol,
        name: displayName(q.symbol, q.longname || q.shortname),
        exchange: exchangeName(q.exchDisp),
        kind: q.typeDisp || ""
    }));
}

function parseSymbolNews(text) {
    return (JSON.parse(text).news || []).map(n => ({
        title: n.title,
        publisher: n.publisher || "",
        url: n.link,
        date: new Date(n.providerPublishTime * 1000).toISOString()
    }));
}

function isOpen(quote, now) {
    return !!quote && quote.opens > 0 && now >= quote.opens && now < quote.closes;
}

function decimals(value, kind) {
    return kind === "CURRENCY" || Math.abs(value) < 1 ? 4 : 2;
}

function formatNumber(value, digits, locale) {
    return Number(value).toLocaleString(locale, "f", digits);
}

function formatPrice(value, quote, locale) {
    if (!value || isNaN(value))
        return "–";
    const kind = quote ? quote.kind : "";
    const text = formatNumber(value, decimals(value, kind), locale);
    if (!quote || !quote.currency || kind === "INDEX" || kind === "CURRENCY")
        return text;
    return text + "\u00a0" + (SIGNS[quote.currency] || quote.currency);
}

// The arrow carries the direction too, so it never depends on color alone.
function formatChange(change, locale) {
    if (change === undefined || change === null || isNaN(change))
        return "";
    const rounded = Math.round(change * 100) / 100;
    const arrow = rounded > 0 ? "▲" : rounded < 0 ? "▼" : "■";
    return arrow + "\u2009" + formatNumber(Math.abs(rounded), 2, locale) + "\u2009%";
}

// Round axis values covering [low, high]
function ticks(low, high, count) {
    const span = high - low;
    if (!(span > 0))
        return [];
    const raw = span / count;
    const power = Math.pow(10, Math.floor(Math.log(raw) / Math.LN10));
    const step = [1, 2, 2.5, 5, 10].map(n => n * power).find(n => n >= raw);
    const out = [];
    for (let i = Math.ceil(low / step); i * step <= high; ++i)
        out.push(i * step);
    return out;
}

// Decimals needed to tell apart axis values that are `step` apart
function digitsFor(step) {
    for (let digits = 0; digits < 8; ++digits) {
        const scaled = step * Math.pow(10, digits);
        if (Math.abs(scaled - Math.round(scaled)) < 1e-6 * scaled)
            return digits;
    }
    return 8;
}

// Full-hour marks (seconds) for a trading day, at most `count` of them.
// `offset` is the local UTC offset in seconds.
function hourTicks(from, to, count, offset) {
    const step = [1, 2, 3, 4, 6, 12, 24].find(h => (to - from) / 3600 / h <= count) * 3600;
    const out = [];
    for (let t = Math.ceil((from + offset) / step) * step - offset; t <= to; t += step)
        out.push(t);
    return out;
}

// ── News ───────────────────────────────────────────────────────────────────

function plain(text) {
    const named = { quot: "\"", amp: "&", lt: "<", gt: ">", apos: "'", ndash: "–", mdash: "—", nbsp: " ", shy: "", hellip: "…", bdquo: "„", ldquo: "“", rdquo: "”", auml: "ä", ouml: "ö", uuml: "ü", Auml: "Ä", Ouml: "Ö", Uuml: "Ü", szlig: "ß", euro: "€" };
    return (text || "").replace(/<[^>]*>/g, "").replace(/&(#x[0-9a-f]+|#\d+|\w+);/gi, (whole, code) => {
        if (code[0] === "#") {
            const value = /^#x/i.test(code) ? parseInt(code.slice(2), 16) : parseInt(code.slice(1), 10);
            return value > 0 && value <= 0x10ffff ? String.fromCodePoint(value) : "";
        }
        return code in named ? named[code] : whole;
    }).trim();
}

function escapeHtml(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

// Article markup reduced to bold, italics and web links. Everything else,
// notably <img>, is dropped so an article cannot make Text load resources.
function safeMarkup(html) {
    return (html || "").replace(/<(\/?)([a-z0-9]+)([^>]*)>/gi, (whole, slash, tag, attributes) => {
        const name = tag.toLowerCase();
        if (["b", "strong", "i", "em"].indexOf(name) >= 0)
            return "<" + slash + (name === "strong" ? "b" : name === "em" ? "i" : name) + ">";
        if (name === "br")
            return "<br>";
        if (name !== "a")
            return "";
        if (slash)
            return "</a>";
        const href = attributes.match(/href=["'](https?:[^"']+)["']/i);
        return href ? "<a href=\"" + webUrl(href[1]) + "\">" : "<a>";
    }).trim();
}

function webUrl(url) {
    return url.replace(/^(https:\/\/www\.tagesschau\.de)\/api2u\/(.+)\.json$/, "$1/$2.html");
}

function parseBlocks(content) {
    const blocks = [];
    for (const part of content || []) {
        if (part.type === "text" && part.value) {
            const text = safeMarkup(part.value);
            // The opening summary comes entirely in bold
            const lead = blocks.length === 0 && text.match(/^<b>((?:(?!<b>)[\s\S])*)<\/b>$/);
            blocks.push(lead ? { kind: "lead", text: lead[1] } : { kind: "text", text: text });
        }
        else if (part.type === "headline" && part.value)
            blocks.push({ kind: "headline", text: plain(part.value) });
        else if (part.type === "quotation" && part.quotation)
            blocks.push({ kind: "quote", text: plain(part.quotation.text) });
    }
    return blocks.filter(block => block.text !== "");
}

function parseTagesschau(text) {
    const data = JSON.parse(text);
    const stories = [];
    for (const item of data.news || data.searchResults || []) {
        if (item.type !== "story" && item.type !== "video")
            continue;
        const images = (item.teaserImage || {}).imageVariants || {};
        const blocks = parseBlocks(item.content);
        stories.push({
            id: item.sophoraId || item.externalId || item.title,
            title: plain(item.title),
            topline: plain(item.topline),
            teaser: plain(item.firstSentence) || (blocks.length ? plain(blocks[0].text) : ""),
            date: item.date || "",
            url: item.detailsweb || item.shareURL || "",
            details: item.details || "",
            ressort: item.ressort || "",
            image: images["16x9-960"] || images["16x9-640"] || images["16x9-512"] || "",
            thumb: images["1x1-256"] || images["1x1-432"] || images["16x9-256"] || "",
            credit: (item.teaserImage || {}).copyright || "",
            breaking: !!item.breakingNews,
            blocks: blocks
        });
    }
    return stories;
}

function xmlTag(xml, tag) {
    const match = xml.match(new RegExp("<" + tag + "(?:\\s[^>]*)?>([\\s\\S]*?)</" + tag + ">"));
    return match ? match[1].replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1").trim() : "";
}

// Feeds escape their markup once more, so undo that before stripping tags.
function xmlText(xml, tag) {
    return plain(plain(xmlTag(xml, tag).replace(/<[^>]*>/g, " ")).replace(/<[^>]*>/g, " ")).replace(/\s+/g, " ");
}

function parseFeed(text) {
    const xml = text.replace(/<(\/?)[a-zA-Z0-9]+:/g, "<$1");
    const items = /<(item|entry)(?:\s[^>]*)?>([\s\S]*?)<\/\1>/g;
    const stories = [];
    let match;
    while ((match = items.exec(xml)) !== null && stories.length < 40) {
        const item = match[2];
        const attribute = pattern => ((item.match(pattern) || [])[1] || "").replace(/&amp;/g, "&");
        const title = xmlText(item, "title");
        const teaser = xmlText(item, "description") || xmlText(item, "summary") || xmlText(item, "content");
        const url = plain(xmlTag(item, "link")) || attribute(/<link[^>]+href=["']([^"']+)["']/);
        const image = attribute(/<enclosure[^>]+url=["']([^"']+\.(?:jpe?g|png|webp)[^"']*)["']/i)
            || attribute(/<content[^>]+url=["']([^"']+)["']/)
            || attribute(/<thumbnail[^>]+url=["']([^"']+)["']/)
            || ((item.replace(/&lt;/g, "<").replace(/&quot;/g, "\"").match(/<img[^>]+src=["']([^"']+)["']/) || [])[1] || "");
        stories.push({
            id: url || title,
            title: title,
            topline: xmlText(item, "category").slice(0, 40),
            teaser: teaser,
            date: xmlTag(item, "pubDate") || xmlTag(item, "published") || xmlTag(item, "updated") || xmlTag(item, "date"),
            url: url,
            details: "",
            ressort: "",
            image: /^https?:/.test(image) ? image : "",
            thumb: /^https?:/.test(image) ? image : "",
            credit: "",
            breaking: /eilmeldung|breaking/i.test(title) || /eilmeldung/i.test(teaser),
            blocks: []
        });
    }
    return stories;
}

// The first of `companies` in a text that is about going public, else "".
// Short words count only on their own: "Tripolis" is not about an IPO.
function ipoCompany(text, companies) {
    const lower = text.toLowerCase();
    if (!/(^|[^a-zäöüß])(ipo|listing)($|[^a-zäöüß])|börsengang|börsengänge|börsenstart|börsennotierung|an die börse|going public|initial public offering/.test(lower))
        return "";
    return companies.find(name => lower.indexOf(name.toLowerCase()) >= 0) || "";
}

// One word of a shell command, whatever a feed puts into its headlines.
function shellQuote(text) {
    return "'" + String(text).replace(/'/g, "'\\''") + "'";
}
