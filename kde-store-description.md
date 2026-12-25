# Tagesschau News Widget

A KDE Plasma 6 widget for following German news (*Eilmeldungen*), custom RSS/Atom feeds, and live stock/crypto prices. Mainly aimed at German speakers — the primary source is tagesschau.de.

---

### Features

* **Read inside the widget** — full tagesschau articles, sections and search, no browser needed
* **Any RSS or Atom feed** — paste an address or pick a suggested one
* **Breaking news** — the panel icon turns red and you get a desktop notification; click it to open the article
* **Market charts** — from one day to all time, with day and 52-week range
* **Watchlists** — find stocks, funds, indices, currencies and crypto by name and star them
* **Movers** — today's US gainers, losers and most active stocks
* **Price in the panel** — pin one symbol next to the widget icon
* **IPO watch** — notifies you when a headline mentions a listing of Anthropic, SpaceX, OpenAI, Stripe, Klarna or Starlink
* **German and English** — follows your system language
* **Fits your desktop** — follows your light or dark color scheme and shows list and detail side by side when wide

---

### Installation

#### Via KDE Store (GUI)
Right-click your panel → *Add Widgets* → *Get New Widgets* → *Download New Plasma Widgets* → search **"Tagesschau"** → Install.

#### Manual (CLI)
```bash
git clone https://github.com/Muddyblack/kde-tagesschau-rss-widget.git
cd kde-tagesschau-rss-widget
kpackagetool6 -t Plasma/Applet -i package
```

---

### Requirements

* KDE Plasma 6.0+
* `plasma5support` (for the executable DataEngine)
* `libnotify` 0.8+ (`notify-send`, for desktop notifications)
