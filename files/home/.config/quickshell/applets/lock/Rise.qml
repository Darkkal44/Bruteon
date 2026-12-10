import QtQuick

// Entrance
Item {
    id: rise

    property bool shown: false
    property int delay: 0
    property real from: 26
    property real k: shown ? 1 : 0

    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height
    opacity: Math.min(1, k)
    transform: Translate { y: (1 - rise.k) * rise.from }

    Behavior on k {
        SequentialAnimation {
            PauseAnimation { duration: rise.shown ? rise.delay : 0 }
            NumberAnimation { duration: rise.shown ? 380 : 220; easing.type: rise.shown ? Easing.OutBack : Easing.InCubic }
        }
    }
}
