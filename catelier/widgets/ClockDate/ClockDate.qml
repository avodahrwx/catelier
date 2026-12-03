import QtQuick
import Yasb.Widgets
import "../../lib"

// A second YASB Clock with the date, a step dimmer than the time. It opens the same calendar
Clock {
    id: clockDate

    property date now: new Date()

    color: clockDate.bar.theme.colors.textSecondary

    settings {
        format: "ddd d MMM"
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
