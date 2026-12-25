import org.kde.plasma.components as PlasmaComponents

// Icon-only button that explains itself on hover and to screen readers
PlasmaComponents.ToolButton {
    id: button
    display: PlasmaComponents.AbstractButton.IconOnly

    PlasmaComponents.ToolTip {
        text: button.text
    }
}
