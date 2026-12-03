import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's GPU at Catelier's third level. Its temperature color was a fixed orange; here it's the theme's warning color
Gpu {
    id: gpu

    settings {
        textColor: theme.colors.textTertiary
        temperatureColor: theme.colors.warning
    }

    CatelierTooltip {
        bar: gpu.bar
        text: gpu.format(qsTr("GPU {info[utilization]:.0f}% · {info[temp]} °C · {info[mem_used]} of {info[mem_total]}"))
    }
}
