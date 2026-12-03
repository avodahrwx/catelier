import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Notifications. Its badge was a fixed red; here it's peach. Its tooltip is what the built-in announces for
// the bar, with the count
Notifications {
    id: notifications

    settings {
        textColor: theme.colors.textSecondary
        badgeColor: theme.colors.warning
    }

    CatelierTooltip {
        bar: notifications.bar
        text: notifications.Accessible.name || qsTr("Notifications")
    }
}
