import QtQuick
import Yasb.Widgets

// YASB's Updates, shown only while updates wait. The icon and label take the theme's warning color (peach) while
// any wait, and the quiet second-level color otherwise. YASB gives it its own tooltip, listing the updates by source
Updates {
    id: updates

    // bySource counts the updates of Windows Update, winget and scoop, the three sources there are
    readonly property bool waiting: Object.values(bySource).some(count => count > 0)

    settings {
        hideWhenNone: true
        textColor: updates.waiting ? theme.colors.warning : theme.colors.textSecondary
    }
}
