import QtQuick
import Yasb.Widgets
import "../../lib"

// A second YASB Clock with the date, dimmer and smaller than the time: 2026-12-03, or Thu 3 Dec after a right click.
// It opens the same calendar
Clock {
    id: clockDate

    property date now: new Date()

    color: clockDate.bar.theme.colors.textSecondary

    settings {
        format: "yyyy-MM-dd"
        alternateFormat: "ddd d MMM"
        font.pixelSize: 12
        font.weight: Font.Normal
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: clockDate.now = new Date()
    }

    CatelierTooltip {
        bar: clockDate.bar
        text: clockDate.now.toLocaleDateString(Qt.locale(), "dddd d MMMM yyyy")
    }
}
