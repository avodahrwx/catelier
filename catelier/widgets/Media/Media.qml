import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Media at Catelier's second level. Its playing color was a fixed green; here it's the accent
Media {
    id: media

    settings {
        textColor: theme.colors.textSecondary
        activeColor: theme.colors.accent
        maxLabelWidth: 180
        imageRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5
    }

    CatelierTooltip {
        bar: media.bar
        text: media.label
    }
}
