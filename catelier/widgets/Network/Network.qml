import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Network at Catelier's second level
Network {
    id: network

    settings {
        textColor: theme.colors.textSecondary
    }

    CatelierTooltip {
        bar: network.bar
        text: [network.connectionName, network.connectionStatus].filter(part => part !== "").join(" · ")
    }
}
