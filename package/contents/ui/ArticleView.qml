pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "Data.js" as Data

ColumnLayout {
    id: article

    required property var widget
    property var story: null
    property bool showBack: true
    signal back

    // Section lists come without the text, it is loaded when opened.
    property var blocks: []
    property var request: null
    property bool loading: false

    spacing: 0

    function load() {
        widget.drop(request);
        request = null;
        loading = false;
        blocks = story ? story.blocks : [];
        scroll.contentItem.contentY = 0;
        if (!story || blocks.length > 0 || !/^https:\/\/www\.tagesschau\.de\/api2u\//.test(story.details))
            return;
        loading = true;
        request = widget.get(story.details, {
            "parse": text => Data.parseBlocks(JSON.parse(text).content),
            "use": result => {
                article.blocks = result;
                article.loading = false;
            }
        }, () => article.loading = false);
    }

    readonly property string storyId: story ? story.id : ""
    onStoryIdChanged: load()
    Component.onCompleted: load()
    Component.onDestruction: widget.drop(request)

    Keys.onEscapePressed: event => {
        if (showBack)
            back();
        else
            event.accepted = false;
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.margins: Kirigami.Units.smallSpacing
        spacing: 0

        PlasmaComponents.ToolButton {
            id: backButton
            visible: article.showBack
            icon.name: "go-previous"
            text: i18n("Back")
            onClicked: article.back()
            Component.onCompleted: if (visible)
                forceActiveFocus()
        }
        Item {
            Layout.fillWidth: true
        }
        PlasmaComponents.ToolButton {
            enabled: !!article.story && article.story.url !== ""
            icon.name: "open-link-symbolic"
            text: i18n("Open in browser")
            onClicked: article.widget.openUrl(article.story.url)
        }
    }

    PlasmaComponents.ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

        Flickable {
            contentHeight: body.implicitHeight + Kirigami.Units.gridUnit * 2
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: body
                // Keep lines readable however wide the widget is
                width: Math.min(parent.width - Kirigami.Units.largeSpacing * 4, Kirigami.Units.gridUnit * 36)
                x: Kirigami.Units.largeSpacing * 2
                spacing: Kirigami.Units.largeSpacing

                Kirigami.ShadowedImage {
                    visible: !!article.story && article.story.image !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(width * 9 / 16)
                    radius: 6
                    source: visible ? article.story.image : ""
                    fillMode: Image.PreserveAspectCrop
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
                }
                PlasmaComponents.Label {
                    visible: !!article.story && article.story.credit !== ""
                    text: visible ? i18n("Photo: %1", article.story.credit) : ""
                    textFormat: Text.PlainText
                    font: Kirigami.Theme.smallFont
                    opacity: 0.65
                    Layout.topMargin: -Kirigami.Units.smallSpacing
                }
                StoryMeta {
                    widget: article.widget
                    story: article.story
                    Layout.fillWidth: true
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    Layout.topMargin: -Kirigami.Units.smallSpacing
                    text: article.story ? article.story.title : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.55
                    font.weight: Font.Bold
                }
                PlasmaComponents.Label {
                    visible: article.blocks.length === 0 && text !== ""
                    Layout.fillWidth: true
                    text: article.story ? article.story.teaser : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    lineHeight: 1.3
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.05
                }
                PlasmaComponents.BusyIndicator {
                    visible: article.loading
                    Layout.alignment: Qt.AlignHCenter
                }

                Repeater {
                    model: article.blocks

                    PlasmaComponents.Label {
                        id: block
                        required property var modelData
                        readonly property bool headline: modelData.kind === "headline"
                        readonly property bool lead: modelData.kind === "lead"
                        readonly property bool quote: modelData.kind === "quote"

                        Layout.fillWidth: true
                        Layout.topMargin: headline ? Kirigami.Units.largeSpacing : 0
                        Layout.leftMargin: quote ? Kirigami.Units.gridUnit : 0
                        text: modelData.text
                        textFormat: modelData.kind === "text" || lead ? Text.StyledText : Text.PlainText
                        wrapMode: Text.Wrap
                        lineHeight: headline ? 1.1 : 1.3
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * (headline || lead ? 1.2 : 1.05)
                        font.weight: headline ? Font.Bold : Font.Normal
                        font.italic: quote
                        linkColor: Kirigami.Theme.linkColor
                        onLinkActivated: link => article.widget.openUrl(link)

                        HoverHandler {
                            cursorShape: block.hoveredLink ? Qt.PointingHandCursor : undefined
                        }
                    }
                }
            }
        }
    }
}
