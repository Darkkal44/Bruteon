import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.services
import qs.components

Item {
    id: wsTrack
    width: row.width
    height: 28
    anchors.verticalCenter: parent.verticalCenter

    property int maxWorkspaces: 6

    property var wsSymbols: ["󰆍", "󰊯", "󰖣", "󰉋", "󰓇", "󰒓"]

    // State
    readonly property int activeIdx: Hyprland.focusedWorkspace ? (Hyprland.focusedWorkspace.id - 1) : 0

    // Slider
    property real prevIdx: activeIdx
    property bool goingRight: true
    property bool slideReady: false
    property real edgeL: activeIdx * 34 + 3
    property real edgeR: activeIdx * 34 + 25
    onActiveIdxChanged: {
        goingRight = activeIdx > prevIdx
        prevIdx = activeIdx
        edgeL = activeIdx * 34 + 3
        edgeR = activeIdx * 34 + 25
    }
    Component.onCompleted: slideReady = true
    Behavior on edgeL {
        enabled: wsTrack.slideReady
        NumberAnimation { duration: wsTrack.goingRight ? 300 : 170; easing.type: Easing.OutCubic }
    }
    Behavior on edgeR {
        enabled: wsTrack.slideReady
        NumberAnimation { duration: wsTrack.goingRight ? 170 : 300; easing.type: Easing.OutCubic }
    }

    Rectangle {
        id: slider
        x: wsTrack.edgeL
        anchors.verticalCenter: parent.verticalCenter
        width: wsTrack.edgeR - wsTrack.edgeL
        height: 22
        radius: Theme.rChip
        color: Theme.peach
        border.color: Theme.line
        border.width: 1.5
        opacity: (wsTrack.activeIdx >= 0 && wsTrack.activeIdx < wsTrack.maxWorkspaces) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

        KeycapShadow {
            offset: 1.5
            radius: parent.radius
            z: -1
        }
    }

    Row {
        id: row
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: wsTrack.maxWorkspaces

            delegate: Item {
                width: 28
                height: 28

                property bool isActive: (index === wsTrack.activeIdx)
                property bool isHovered: mouseArea.containsMouse

                property var workspaceObj: {
                    var list = Hyprland.workspaces.values;
                    var targetId = index + 1;
                    for (var i = 0; i < list.length; i++) {
                        if (list[i] && list[i].id === targetId) return list[i];
                    }
                    return null;
                }

                property bool isOccupied: workspaceObj !== null
                property bool isUrgent: workspaceObj ? workspaceObj.urgent : false
                property bool isFullscreen: workspaceObj ? workspaceObj.hasFullscreen : false

                property var toplevelList: (workspaceObj && workspaceObj.toplevels) ? workspaceObj.toplevels.values : []

                property real urgentPulse: 1.0
                SequentialAnimation on urgentPulse {
                    running: isUrgent && !isActive
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                }

                onIsUrgentChanged: if (!isUrgent) urgentPulse = 1.0
                onIsActiveChanged: if (isActive) urgentPulse = 1.0

                property string windowListText: {
                    var names = []
                    for (var i = 0; i < toplevelList.length; i++) {
                        var tl = toplevelList[i];
                        if (!tl) continue;

                        var name = "";
                        if (tl.wayland && tl.wayland.appId) {
                            name = tl.wayland.appId;
                        } else if (tl.lastIpcObject && tl.lastIpcObject.class) {
                            name = tl.lastIpcObject.class;
                        }

                        if (name) {
                            var formattedName = AppState.appName(name);
                            if (names.indexOf(formattedName) === -1) {
                                names.push(formattedName);
                            }
                        }
                    }
                    return names.join(" • ");
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: Theme.rChip
                    color: Theme.primary
                    opacity: (isHovered && !isActive) ? 0.12 : 0.0
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                }

                // Label
                Text {
                    anchors.centerIn: parent
                    text: wsTrack.wsSymbols[index] || (index + 1)
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.bold: true
                    scale: isActive ? 1.0 : (isHovered ? 1.06 : 1.0)

                    color: isActive ? Theme.textOn(Theme.peach) : (isUrgent ? Theme.rose : Theme.ink)

                    opacity: isActive ? 1.0 :
                             (isUrgent ? urgentPulse :
                             (isHovered ? 0.95 : (isOccupied ? 0.9 : (Theme.isDark ? 0.58 : 0.40))))

                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + (index + 1) + " })");
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: -row.spacing / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 8
                    color: Theme.ink
                    opacity: (isActive || (index + 1 === wsTrack.activeIdx) || index === wsTrack.maxWorkspaces - 1) ? 0.0 : 0.15
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                }

                // Occupied
                Rectangle {
                    id: occupiedBar
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    anchors.horizontalCenter: parent.horizontalCenter

                    width: (isOccupied && !isActive) ? 6 : 0
                    height: 3
                    radius: 1.5

                    color: isFullscreen ? Theme.primary : Theme.ink
                    border.color: Theme.line
                    border.width: 1
                    opacity: (isOccupied && !isActive) ? 0.8 : 0.0

                    Behavior on width { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                }

                // Hover delay
                property bool tipReady: false
                Timer {
                    id: tipTimer
                    interval: 700
                    running: isHovered
                    onTriggered: parent.tipReady = true
                }
                onIsHoveredChanged: if (!isHovered) tipReady = false

                // Tooltip
                Item {
                    id: tooltip
                    anchors.top: parent.bottom
                    anchors.topMargin: Theme.spSm
                    anchors.horizontalCenter: parent.horizontalCenter
                    z: 100

                    width: tooltipContent.width
                    height: tooltipContent.height

                    opacity: (tipReady && isHovered && isOccupied && windowListText !== "") ? 1.0 : 0.0
                    scale: opacity

                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

                    KeycapShadow {
                        target: tooltipContent
                        offset: 2
                        radius: Theme.rChip
                    }

                    Rectangle {
                        id: tooltipContent
                        width: tooltipText.width + 16
                        height: tooltipText.height + 8
                        radius: Theme.rChip

                        color: Theme.surface_container
                        border.color: Theme.line
                        border.width: 1.5

                        Text {
                            id: tooltipText
                            anchors.centerIn: parent
                            text: windowListText
                            color: Theme.on_surface
                            font.pixelSize: Theme.fsSmall
                            font.bold: true
                            font.family: Theme.font
                        }
                    }
                }
            }
        }
    }

    // Scroll
    MouseArea {
        id: scrollArea
        anchors.fill: parent
        propagateComposedEvents: true
        onPressed: (mouse) => { mouse.accepted = false; }
        onClicked: (mouse) => { mouse.accepted = false; }
        onWheel: (wheel) => {
            var target = wsTrack.activeIdx + (wheel.angleDelta.y > 0 ? -1 : 1);
            if (target >= 0 && target < wsTrack.maxWorkspaces) {
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + (target + 1) + " })");
            }
        }
    }
}
