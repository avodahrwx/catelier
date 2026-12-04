import QtQuick
import "../amnweb.controlcenter" as Addon
import "../../lib"

// amnweb's Control Center addon with Catelier's options: a sliders icon at the second level, and tiles and cards rounded
// like the rest of the bar. Updating the addon leaves this file alone
Addon.ControlCenter {
    id: controls

    settings {
        icon: "\ue9e9"
        textColor: theme.colors.textSecondary
        tileRadius: theme["purrlescence"]?.radius ?? 8 // qmllint disable missing-property
        cardRadius: theme["purrlescence"]?.radius ?? 8 // qmllint disable missing-property
    }

    CatelierTooltip {
        bar: controls.bar
        text: qsTr("Quick settings")
    }
}
