import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Clock with the time, at Catelier's first level. The theme's bar font has tabular figures, so the width holds
Clock {
    id: clock

    property date now: new Date()

    settings {
        format: "HH:mm"
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: clock.now = new Date()
    }

    CatelierTooltip {
        bar: clock.bar
        text: clock.now.toLocaleDateString(Qt.locale(), "dddd d MMMM yyyy")
    }
}
