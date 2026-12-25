pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "Data.js" as Data

PlasmaComponents.ScrollView {
    id: page

    required property var widget
    property string kind: "rss"
    signal finished

    readonly property var suggestions: [
        {
            "name": "ZDFheute",
            "url": "https://www.zdf.de/rss/zdf/nachrichten"
        },
        {
            "name": "Spiegel",
            "url": "https://www.spiegel.de/schlagzeilen/index.rss"
        },
        {
            "name": "Zeit",
            "url": "https://newsfeed.zeit.de/index"
        },
        {
            "name": "n-tv",
            "url": "https://www.n-tv.de/rss"
        },
        {
            "name": "heise",
            "url": "https://www.heise.de/rss/heise-atom.xml"
        },
        {
            "name": "BBC News",
            "url": "https://feeds.bbci.co.uk/news/rss.xml"
        }
    ]
    readonly property bool complete: nameField.text.trim() !== "" && (kind === "finance" ? Data.splitSymbols(sourceField.text).length > 0 : /^https?:\/\/\S+$/.test(sourceField.text.trim()))

    function add(name: string, source: string) {
        widget.addFeed({
            "name": name,
            "type": kind,
            "url": kind === "finance" ? "finance-board" : source,
            "symbols": kind === "finance" ? Data.splitSymbols(source).join(",") : "",
            "icon": ""
        });
        finished();
    }

    PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff
    Component.onCompleted: nameField.forceActiveFocus()

    Flickable {
        contentHeight: form.implicitHeight + Kirigami.Units.gridUnit * 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: form
            x: Kirigami.Units.gridUnit
            y: Kirigami.Units.gridUnit
            width: Math.min(parent.width - Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 28)
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Heading {
                level: 2
                text: i18n("Add to your widget")
            }
            Chips {
                Layout.fillWidth: true
                stretch: true
                value: page.kind
                options: [
                    {
                        "id": "rss",
                        "name": i18n("News feed")
                    },
                    {
                        "id": "finance",
                        "name": i18n("Watchlist")
                    }
                ]
                onPicked: id => page.kind = id
            }

            PlasmaComponents.Label {
                text: i18n("Name")
            }
            PlasmaComponents.TextField {
                id: nameField
                Layout.fillWidth: true
                Layout.topMargin: -Kirigami.Units.smallSpacing
                placeholderText: page.kind === "finance" ? i18n("e.g. My portfolio") : i18n("e.g. Local news")
            }
            PlasmaComponents.Label {
                text: page.kind === "finance" ? i18n("Symbols, separated by commas") : i18n("RSS or Atom address")
            }
            PlasmaComponents.TextField {
                id: sourceField
                Layout.fillWidth: true
                Layout.topMargin: -Kirigami.Units.smallSpacing
                placeholderText: page.kind === "finance" ? "^GDAXI, SAP.DE, BTC-USD" : "https://…"
                onAccepted: if (page.complete)
                    page.add(nameField.text.trim(), text.trim())
            }
            PlasmaComponents.Label {
                visible: page.kind === "finance"
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                text: i18n("One symbol is enough to start. You can search for more by name afterwards.")
            }

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Button {
                    text: page.kind === "finance" ? i18n("Add watchlist") : i18n("Add feed")
                    icon.name: "list-add"
                    enabled: page.complete
                    onClicked: page.add(nameField.text.trim(), sourceField.text.trim())
                }
                PlasmaComponents.Button {
                    text: i18n("Cancel")
                    flat: true
                    onClicked: page.finished()
                }
            }

            PlasmaComponents.Label {
                visible: page.kind === "rss"
                Layout.topMargin: Kirigami.Units.largeSpacing
                text: i18n("Or pick one")
                font.weight: Font.DemiBold
            }
            Flow {
                visible: page.kind === "rss"
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: page.suggestions
                    PlasmaComponents.Button {
                        required property var modelData
                        text: modelData.name
                        icon.name: "list-add"
                        enabled: !page.widget.feedList.some(feed => feed.url === modelData.url)
                        onClicked: page.add(modelData.name, modelData.url)
                    }
                }
            }
        }
    }
}
