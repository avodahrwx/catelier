pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar

// One of Taboret's pills: the widgets config.yaml lists under `name`, on a rounded background. Its color and sizes
// come from the Purrlescence theme when the bar uses it, otherwise from YASB's theme and these defaults. When none of
// its widgets show, the pill is 0 wide and draws nothing.
Item {
    id: pill

    required property string name
    required property BarBase bar
    // A pill holding a single icon, such as the launcher or the power button, gets more room at its ends
    property bool iconOnly: false
    // The most room the pill may take; its widgets are cut off past it
    property real maxWidth: Number.POSITIVE_INFINITY

    readonly property var purr: bar.theme["purrlescence"] ?? null // qmllint disable missing-property
    readonly property int ends: iconOnly ? (purr?.iconPillPadding ?? 10) : (purr?.pillPadding ?? 6)
    readonly property bool shown: slot.contentLength > 0

    // YASB keeps a hidden widget's place and the space beside it. Widgets that hide say so with `shown`, which doesn't
    // depend on visibility, so their Loader can be hidden from it without hiding them for good.
    function leaveOutHiddenWidgets() {
        const children = slot.content.children
        for (let i = 0; i < children.length; i++) {
            const loader = children[i] as Loader
            if (loader)
                loader.visible = Qt.binding(() => loader.status === Loader.Ready && loader.item !== null
                    && loader.item.shown !== false)
        }
    }

    width: shown ? Math.min(slot.contentLength + 2 * ends, maxWidth) : 0
    height: parent ? parent.height : 0
    clip: true

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: pill.purr?.pillInset ?? 4
        anchors.bottomMargin: pill.purr?.pillInset ?? 4
        visible: pill.shown
        radius: Math.min(pill.purr?.pillRadius ?? 6, height / 2)
        color: pill.purr?.pill ?? pill.bar.theme.colors.card
    }

    WidgetSlot {
        id: slot

        name: pill.name
        bar: pill.bar
        x: pill.ends
        // A pill cut short by maxWidth cuts its widgets off one end padding before its edge
        width: Math.max(0, pill.width - 2 * pill.ends)
        height: pill.height
        clip: true
        spacing: pill.purr?.widgetSpacing ?? 12
    }

    Connections {
        target: slot.content
        function onChildrenChanged() { pill.leaveOutHiddenWidgets() }
    }

    Component.onCompleted: leaveOutHiddenWidgets()
}
