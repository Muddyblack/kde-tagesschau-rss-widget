import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Shown above content that is still there but could not be refreshed
RowLayout {
    id: notice

    property string message: ""
    property string lastUpdate: ""
    signal retry

    visible: message !== ""
    Layout.fillWidth: true
    Layout.leftMargin: Kirigami.Units.largeSpacing
    Layout.rightMargin: Kirigami.Units.smallSpacing

    Kirigami.Icon {
        source: "data-warning"
        Layout.preferredWidth: Kirigami.Units.iconSizes.small
        Layout.preferredHeight: Kirigami.Units.iconSizes.small
    }
    PlasmaComponents.Label {
        Layout.fillWidth: true
        text: notice.lastUpdate ? i18n("%1. Last updated %2.", notice.message, notice.lastUpdate) : notice.message
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font: Kirigami.Theme.smallFont
    }
    PlasmaComponents.ToolButton {
        text: i18n("Try again")
        onClicked: notice.retry()
    }
}
