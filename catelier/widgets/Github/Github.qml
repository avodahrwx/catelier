import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's GitHub, shown only while there are notifications. Its badge was a fixed red; here it's peach, Catelier's
// "waiting for you". Its tooltip is what the built-in announces for the bar, with the unread count
Github {
    id: github

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        hideEmpty: true
        textColor: theme.colors.textSecondary
        badgeColor: theme.colors.warning
        unreadColor: theme.colors.accent
    }

    CatelierTooltip {
        bar: github.bar
        text: github.Accessible.name || qsTr("GitHub notifications")
    }
}
