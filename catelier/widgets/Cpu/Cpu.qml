import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's CPU at Catelier's third level
Cpu {
    id: cpu

    settings {
        textColor: theme.colors.textTertiary
    }

    CatelierTooltip {
        bar: cpu.bar
        text: cpu.format(qsTr("CPU {info[percent][total]:.0f}% · {info[freq][current]:.0f} MHz"))
    }
}
