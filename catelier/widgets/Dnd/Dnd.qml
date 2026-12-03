import QtQuick
import Yasb.Widgets

// YASB's do not disturb: dim while off, accent while on, since it's a focus mode. It has its own tooltip
Dnd {
    settings {
        textColor: theme.colors.textSecondary
        priorityColor: theme.colors.accent
        alarmsColor: theme.colors.accent
    }
}
