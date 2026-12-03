import QtQuick
import Yasb.Widgets

// YASB's Notifications. Its badge was a fixed red; here it's peach. It has its own tooltip
Notifications {
    settings {
        textColor: theme.colors.textSecondary
        badgeColor: theme.colors.warning
    }
}
