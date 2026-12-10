import QtQuick
import qs.services

// Root
Item {
    id: root

    // Config
    property Item target: null
    property int index: 0
    property bool active: false
    width: 0
    height: 0
    visible: false

    onActiveChanged: {
        if (!target) return;
        if (active) {
            seq.stop();
            target.opacity = 0;
            target.scale = 0.96;
            seq.start();
        }
    }

    SequentialAnimation {
        id: seq
        PauseAnimation { duration: 60 + root.index * Theme.stagger }
        ParallelAnimation {
            NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: Theme.durMed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root.target; property: "scale"; to: 1; duration: Theme.durSlow; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
    }
}
