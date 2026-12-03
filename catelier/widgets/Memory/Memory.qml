import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Memory at Catelier's third level
Memory {
    id: memory

    settings {
        textColor: theme.colors.textTertiary
    }

    CatelierTooltip {
        bar: memory.bar
        text: memory.format(qsTr("Memory {virtual_mem_percent:.0f}% · {virtual_mem_used} of {virtual_mem_total}"))
    }
}
