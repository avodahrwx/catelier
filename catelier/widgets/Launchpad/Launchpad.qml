import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Launchpad as Catelier's launcher: the icon at the second level, group corners and tile spacing from the theme
Launchpad {
    id: launchpad

    settings {
        // No hotkey by default: YASB's alt+l clashes with the alt+h/j/k/l focus keys many tiling setups use. Set one here, such as "win+a"
        hotkey: ""
        textColor: theme.colors.textSecondary
        groupRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5
        tilePadding: theme["purrlescence"]?.compact ? 24 : 32
    }

    CatelierTooltip {
        bar: launchpad.bar
        text: qsTr("Apps")
    }
}
