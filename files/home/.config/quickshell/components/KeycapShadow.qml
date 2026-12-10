import QtQuick
import qs.services

// Root
Rectangle {
    id: root

    // Config
    property Item target: parent
    property real offset: 3
    readonly property real o: offset * Theme.shadowScale

    anchors.fill: target
    anchors.topMargin: o
    anchors.leftMargin: o
    anchors.bottomMargin: -o
    anchors.rightMargin: -o
    color: Theme.shadow
}
