import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../services"

Scope {
    id: root

    property bool active: false
    property string path: ""
    property point origin

    IpcHandler {
        target: "wall"
        function reveal(path: string, x: int, y: int): void {
            root.active = false;
            root.path = path;
            root.origin = Qt.point(x, y);
            root.active = true;
            giveUp.restart();
        }
    }

    function apply() {
        Quickshell.execDetached(["awww", "img", root.path, "--transition-type", "none"]);
        cleanup.restart();
    }

    Timer {
        id: cleanup
        interval: 350
        onTriggered: { giveUp.stop(); root.active = false; }
    }

    Timer {
        id: giveUp
        interval: 3000
        onTriggered: { root.apply(); root.active = false; }
    }

    Variants {
        model: Quickshell.screens

        LazyLoader {
            required property var modelData
            active: root.active

            PanelWindow {
                id: win
                screen: modelData
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.namespace: "quickshell-reveal"
                anchors { top: true; bottom: true; left: true; right: true }
                mask: Region {}

                readonly property real cx: Math.max(190, Math.min(width - 190, root.origin.x - modelData.x))
                readonly property real cy: Math.max(130, Math.min(height - 130, root.origin.y - modelData.y))

                property real pop: 0
                property real grow: 0

                function lerp(a, b) { return a + (b - a) * grow; }

                Rectangle {
                    x: card.x + 12 * (1 - win.grow)
                    y: card.y + 12 * (1 - win.grow)
                    width: card.width
                    height: card.height
                    radius: card.radius
                    color: Theme.shadow
                    visible: card.visible
                }

                ClippingRectangle {
                    id: card
                    x: win.lerp(win.cx - 160 * win.pop, -6)
                    y: win.lerp(win.cy - 100 * win.pop, -6)
                    width: win.lerp(320 * win.pop, win.width + 12)
                    height: win.lerp(200 * win.pop, win.height + 12)
                    radius: 16 * (1 - win.grow)
                    color: Theme.base
                    border.width: 4
                    border.color: Theme.line
                    contentInsideBorder: false
                    visible: win.pop > 0.02

                    Image {
                        x: -card.x
                        y: -card.y
                        width: win.width
                        height: win.height
                        source: "file://" + root.path
                        sourceSize.width: win.width
                        sourceSize.height: win.height
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        onStatusChanged: if (status === Image.Ready) run.start()
                    }
                }

                SequentialAnimation {
                    id: run
                    NumberAnimation { target: win; property: "pop"; to: 1; duration: 280; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                    PauseAnimation { duration: 160 }
                    NumberAnimation { target: win; property: "grow"; to: 1; duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.7, 0, 0.2, 1, 1, 1] }
                    ScriptAction { script: root.apply() }
                }
            }
        }
    }
}
