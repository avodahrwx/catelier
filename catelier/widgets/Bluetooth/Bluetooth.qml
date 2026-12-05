import QtQuick
import Yasb.Widgets

// YASB's Bluetooth at Catelier's second level; connected shows in the accent. It has its own tooltip
Bluetooth {
    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textSecondary
    }
}
