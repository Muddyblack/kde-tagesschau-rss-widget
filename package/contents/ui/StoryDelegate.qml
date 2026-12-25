import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// One story: text with a thumbnail, or the large lead with a full picture
T.AbstractButton {
    id: item

    required property var modelData
    required property int index
    required property var widget
    property bool lead: false
    property bool selected: false

    readonly property bool bigPicture: lead && modelData.image !== ""
    readonly property real titleSize: Kirigami.Theme.defaultFont.pointSize

    width: ListView.view ? ListView.view.width : 0
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    leftPadding: Kirigami.Units.largeSpacing * 2
    rightPadding: Kirigami.Units.largeSpacing * 2
    topPadding: Kirigami.Units.largeSpacing
    bottomPadding: Kirigami.Units.largeSpacing
    hoverEnabled: true
    text: modelData.title
    Accessible.name: modelData.title
    Accessible.description: modelData.teaser
    Keys.onReturnPressed: clicked()

    background: Rectangle {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        radius: 6
        color: item.selected ? Qt.alpha(Kirigami.Theme.highlightColor, 0.2) : Qt.alpha(Kirigami.Theme.textColor, item.hovered || item.activeFocus ? 0.07 : 0)
    }

    contentItem: GridLayout {
        columns: item.bigPicture ? 1 : 2
        columnSpacing: Kirigami.Units.largeSpacing * 2
        rowSpacing: Kirigami.Units.largeSpacing

        Kirigami.ShadowedImage {
            visible: item.bigPicture
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(width * 9 / 16)
            radius: 6
            source: item.bigPicture ? item.modelData.image : ""
            fillMode: Image.PreserveAspectCrop
            color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Math.round(Kirigami.Units.smallSpacing / 2)

            StoryMeta {
                widget: item.widget
                story: item.modelData
                Layout.fillWidth: true
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: item.modelData.title
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                font.pointSize: item.titleSize * (item.lead ? 1.35 : 1.05)
                font.weight: item.lead ? Font.Bold : Font.DemiBold
            }
            PlasmaComponents.Label {
                visible: item.lead && text !== ""
                Layout.fillWidth: true
                text: item.modelData.teaser
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                opacity: 0.8
            }
        }

        Kirigami.ShadowedImage {
            visible: !item.bigPicture && item.modelData.thumb !== ""
            Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
            Layout.preferredHeight: Kirigami.Units.gridUnit * 3.5
            Layout.alignment: Qt.AlignTop
            radius: 6
            source: visible ? item.modelData.thumb : ""
            fillMode: Image.PreserveAspectCrop
            color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
        }
    }
}
