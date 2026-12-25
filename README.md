<p align="center">
  <img src="./readme/icon.svg" width="120" alt="Tagesschau Widget">
</p>

<h1 align="center">Tagesschau Widget</h1>

<p align="center">
  <a href="https://store.kde.org/p/2360974/">
    <img src="https://img.shields.io/badge/KDE_Store-Download-1d99f3?style=for-the-badge&logo=kde&logoColor=white" alt="KDE Store" />
  </a>
  <img src="https://img.shields.io/badge/KDE_Plasma-6.0%2B-1d99f3?style=for-the-badge&logo=kde&logoColor=white" alt="KDE Plasma 6.0+" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="License: MIT" />
  </a>
  <a href="https://store.kde.org/p/2360974/">
    <img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fapi.pling.com%2Focs%2Fv1%2Fcontent%2Fdata%3Fsearch%3Dtagesschau%2Brss%2Bwidget%26format%3Djson&query=%24.data%5B0%5D.downloads&label=Downloads&style=for-the-badge&color=1d99f3&logo=kde&logoColor=white" alt="KDE Store Downloads" />
  </a>
    <a href="https://github.com/Muddyblack/kde-tagesschau-rss-widget/releases">
    <img src="https://img.shields.io/github/downloads/Muddyblack/kde-tagesschau-rss-widget/total?style=for-the-badge&logo=github&logoColor=white&label=GitHub%20Downloads&color=blue" alt="GitHub Downloads" />
  </a>
  <img src="https://img.shields.io/badge/Started-May_2026-9c27b0?style=for-the-badge" alt="Project started May 2026" />
</p>

<p align="center">
  <img src="./readme/news.png" alt="News view with the top story and headlines" width="270"/>
  <img src="./readme/article.png" alt="Article opened inside the widget" width="270"/>
  <img src="./readme/markets.png" alt="Markets view with a price chart and watchlist" width="270"/>
</p>

<p align="center">
  <img src="./readme/wide.png" alt="Wide layout with list and detail side by side" width="810"/>
</p>

A KDE Plasma 6 panel widget for following German news (*Eilmeldungen*), custom RSS feeds, and live stock/crypto prices.

> Mainly aimed at German speakers — the primary news source is [tagesschau.de](https://www.tagesschau.de), most content and categories are in German.

---

## What it does

**News**

- **Read inside the widget** — click a story for the full tagesschau article, no browser needed
- **Sections and search** — Inland, Ausland, Wirtschaft, Sport, Wissen, Investigativ, or search all of tagesschau
- **Any RSS or Atom feed** — paste an address or pick a suggested one, with your own icon if you like
- **Breaking news** — the panel icon turns red and you get a desktop notification; click it to open the article
- **IPO watch** — notifies you when a headline mentions a listing of Anthropic, SpaceX, OpenAI, Stripe, Klarna or Starlink

**Markets**

- **Charts from one day to all time** — hover to read single values, with day and 52-week range
- **Watchlists** — search stocks, funds, indices, currencies and crypto by name and star them; right-click a row to move or remove it
- **Movers** — today's US gainers, losers and most active stocks
- **Price in the panel** — pin one symbol next to the widget icon

**Everywhere**

- German and English, following your system language
- Follows your Plasma color scheme, light or dark, and your number format
- Shows list and detail side by side when you make it wide, e.g. on the desktop
- <kbd>Ctrl</kbd>+<kbd>F</kbd> searches, <kbd>F5</kbd> refreshes

---

## Requirements

| Dependency | Why |
|---|---|
| KDE Plasma 6.0+ | widget host |
| `plasma5support` | needed for the `executable` DataEngine |
| `libnotify` 0.8+ (`notify-send`) | desktop notifications for breaking news and IPO hits |

---

## Install

### Manual

```bash
git clone https://github.com/Muddyblack/kde-tagesschau-rss-widget.git
cd kde-tagesschau-rss-widget
kpackagetool6 -t Plasma/Applet -i package
# update existing install:
kpackagetool6 -t Plasma/Applet -u package
```

Right-click your panel → *Add Widgets* → search **"Tagesschau"**.

Remove:

```bash
kpackagetool6 -t Plasma/Applet -r org.muddyblack.tagesschauWidget
```

### Dev install

```bash
make install
# or
./test_install.sh
```

Installs as a separate test widget so you don't clobber your running one.

Remove test version:

```bash
kpackagetool6 -t Plasma/Applet -r org.muddyblack.tagesschauWidgetTest
rm -f ~/.local/share/icons/hicolor/scalable/apps/org.muddyblack.tagesschauWidgetTest.svg
```

### NixOS (flake)

```nix
{
  inputs.tagesschau-widget.url = "github:Muddyblack/kde-tagesschau-rss-widget";

  outputs = { self, nixpkgs, tagesschau-widget, ... }: {
    nixosConfigurations.mybox = nixpkgs.lib.nixosSystem {
      modules = [
        ({ pkgs, ... }: {
          environment.systemPackages = [
            tagesschau-widget.packages.${pkgs.system}.default
          ];
        })
      ];
    };
  };
}
```

### Pack as `.plasmoid`

```bash
make pack
# produces tagesschau-widget-<version>.plasmoid
```

---

## How it works

**Tagesschau** — the front page comes from `https://www.tagesschau.de/api2u/homepage` every 5 minutes. Sections and search have their own endpoints and are loaded when you open them.

**RSS and Atom** — takes title, link, description, date and image from each entry. Markup is stripped.

**Markets** — everything comes from the Yahoo Finance chart API, refreshed every minute while the widget is open. A pinned panel price refreshes every 2 minutes. Changes are against the previous close. Prices can be delayed, depending on the exchange.

**IPO watch** — every refresh checks titles and teasers for a company from the list together with a word like `börsengang`, `ipo` or `going public`.

---

## Development

```bash
make view      # preview in planar mode
make view-h    # preview in horizontal panel
make install   # install test version
make pack      # build .plasmoid archive
make translations   # compile po/*.po after editing them
qmltestrunner -input tests   # unit tests
```
