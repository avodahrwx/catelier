import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Launchpad as Catelier's launcher: the icon at the second level, group corners and tile spacing from the theme
Launchpad {
    id: launchpad

    settings {
        textColor: theme.colors.textSecondary
        groupRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5
        tilePadding: theme["purrlescence"]?.compact ? 24 : 32
    }

    CatelierTooltip {
        bar: launchpad.bar
        text: qsTr("Apps")
    }
}
