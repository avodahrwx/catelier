import QtQuick
import Yasb.Widgets

// YASB's GitHub, shown only while there are notifications. Its badge was a fixed red; here it's peach, Catelier's
// "waiting for you". It has its own tooltip
Github {
    settings {
        hideEmpty: true
        textColor: theme.colors.textSecondary
        badgeColor: theme.colors.warning
        unreadColor: theme.colors.accent
    }
}
