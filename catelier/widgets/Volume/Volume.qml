import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Volume at Catelier's second level. Its tooltip says what the built-in announces for the bar: the level, or
// that it's muted
Volume {
    id: volume

    settings {
        textColor: theme.colors.textSecondary
    }

    CatelierTooltip {
        bar: volume.bar
        text: volume.Accessible.name || qsTr("Volume")
    }
}
