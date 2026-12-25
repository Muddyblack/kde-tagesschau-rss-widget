import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// "Breaking · Topline · 19 min ago"
RowLayout {
    id: meta

    required property var widget
    required property var story

    spacing: Kirigami.Units.smallSpacing

    function timeAgo(text: string): string {
        const date = new Date(text);
        if (!text || isNaN(date))
            return "";
        const minutes = Math.max(0, Math.floor((Date.now() - date.getTime()) / 60000));
        if (minutes < 1)
            return i18n("Just now");
        if (minutes < 60)
            return i18np("%1 min ago", "%1 min ago", minutes);
        const hours = Math.floor(minutes / 60);
        if (hours < 24)
            return i18np("%1 hr ago", "%1 hrs ago", hours);
        if (hours < 24 * 7)
            return i18np("%1 day ago", "%1 days ago", Math.floor(hours / 24));
        return date.toLocaleDateString(Qt.locale(), Locale.ShortFormat);
    }

    Rectangle {
        visible: !!meta.story && meta.story.breaking
        implicitWidth: breaking.implicitWidth + Kirigami.Units.smallSpacing * 2
        implicitHeight: breaking.implicitHeight
        radius: 3
        color: "#c4232f"

        PlasmaComponents.Label {
            id: breaking
            anchors.centerIn: parent
            text: i18n("Breaking")
            color: "white"
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            font.weight: Font.Bold
        }
    }
    PlasmaComponents.Label {
        visible: text !== ""
        text: meta.story ? meta.story.topline : ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Kirigami.Theme.linkColor
        font.pointSize: Kirigami.Theme.smallFont.pointSize
        font.weight: Font.DemiBold
        Layout.fillWidth: true
        Layout.maximumWidth: Math.ceil(implicitWidth) + 1
    }
    PlasmaComponents.Label {
        text: meta.story ? meta.timeAgo(meta.story.date) : ""
        font: Kirigami.Theme.smallFont
        opacity: 0.7
    }
    Item {
        Layout.fillWidth: true
    }
}
