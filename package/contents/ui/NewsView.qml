pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

// Narrow: a list that opens articles in place. Wide: list and article.
Item {
    id: view

    required property var widget
    required property bool wide

    property var openStory: null
    readonly property var article: openStory || (wide && list.stories.length > 0 ? list.stories[0] : null)
    readonly property bool reading: !wide && openStory !== null
    readonly property bool busy: widget.onFrontPage ? widget.isLoading : widget.sideLoading
    readonly property string problem: widget.onFrontPage ? widget.errorMsg : widget.sideError

    Connections {
        target: view.widget
        function onStoriesChanged() {
            list.update();
        }
        function onRessortChanged() {
            view.openStory = null;
        }
        function onNewsQueryChanged() {
            view.openStory = null;
        }
        function onShownFeedChanged() {
            view.openStory = null;
        }
    }

    ColumnLayout {
        id: listPane
        width: view.wide ? Math.round(view.width * 0.42) : view.width
        height: view.height
        visible: !view.reading
        spacing: 0

        Chips {
            visible: view.widget.isTagesschau && view.widget.newsQuery === ""
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            value: view.widget.ressort
            options: [
                {
                    "id": "",
                    "name": i18n("Top stories")
                },
                {
                    "id": "inland",
                    "name": i18n("Domestic")
                },
                {
                    "id": "ausland",
                    "name": i18n("International")
                },
                {
                    "id": "wirtschaft",
                    "name": i18n("Business")
                },
                {
                    "id": "sport",
                    "name": i18n("Sports")
                },
                {
                    "id": "wissen",
                    "name": i18n("Science")
                },
                {
                    "id": "investigativ",
                    "name": i18n("Investigative")
                }
            ]
            onPicked: id => view.widget.ressort = id
        }

        StaleNotice {
            message: list.count > 0 ? view.problem : ""
            lastUpdate: view.widget.lastUpdate
            onRetry: view.widget.refreshAll()
        }

        PlasmaComponents.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

            ListView {
                id: list

                property var stories: []

                // A new array rebuilds the list and loses the scroll position,
                // so only hand one over when there is something new in it.
                function update() {
                    const next = view.widget.stories;
                    const key = array => array.map(story => story.id + story.title + story.breaking).join("\n");
                    if (key(next) === key(stories))
                        return;
                    stories = next;
                }

                Component.onCompleted: update()
                model: stories
                clip: true
                activeFocusOnTab: true
                keyNavigationEnabled: true
                boundsBehavior: Flickable.StopAtBounds
                topMargin: Kirigami.Units.smallSpacing
                bottomMargin: Kirigami.Units.largeSpacing

                delegate: StoryDelegate {
                    widget: view.widget
                    // The front page opens with its top story
                    lead: index === 0 && !view.wide && view.widget.onFrontPage && view.widget.newsQuery === ""
                    selected: view.wide && !!view.article && view.article.id === modelData.id
                    onClicked: view.openStory = modelData
                }

                PlasmaExtras.PlaceholderMessage {
                    anchors.centerIn: parent
                    width: parent.width - Kirigami.Units.gridUnit * 4
                    visible: list.count === 0 && !view.busy
                    iconName: view.problem ? "network-disconnect" : "search"
                    text: view.problem || i18n("Nothing found")
                    explanation: view.problem ? i18n("The feed could not be loaded.") : view.widget.newsQuery ? i18n("No story matches “%1”.", view.widget.newsQuery) : i18n("This feed has no stories right now.")
                }
                PlasmaComponents.BusyIndicator {
                    anchors.centerIn: parent
                    visible: list.count === 0 && view.busy
                }
            }
        }
    }

    Kirigami.Separator {
        visible: view.wide
        x: listPane.width
        height: parent.height
    }

    Loader {
        x: view.wide ? listPane.width + 1 : 0
        width: view.width - x
        height: view.height
        active: view.wide || view.reading
        sourceComponent: ArticleView {
            widget: view.widget
            story: view.article
            showBack: !view.wide
            onBack: {
                view.openStory = null;
                list.forceActiveFocus();
            }
        }
    }
}
