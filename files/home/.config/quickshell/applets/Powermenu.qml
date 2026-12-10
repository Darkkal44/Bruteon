import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../components"
import "../services"

ShellRoot {
    id: root

    property bool isReady: false

    // State
    Connections {
        target: AppState
        function onPowerOpenChanged() {
            root.isReady = AppState.powerOpen;
            if (AppState.powerOpen) {
                layout.activeIndex = 0;
                layout.forceActiveFocus();
            }

        }
    }

    function closeApplet() {
        AppState.powerOpen = false;
    }


    Shortcut {
        sequence: "Escape"
        enabled: AppState.powerOpen
        onActivated: root.closeApplet()
    }

    PanelWindow {
        id: window
        focusable: AppState.powerOpen
        visible: AppState.powerOpen

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        Region {
            id: barClear
            y: 54
            width: window.width
            height: Math.max(0, window.height - 54)
        }

        mask: barClear

        HyprlandFocusGrab {
            id: grab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: root.isReady && AppState.powerOpen
            onCleared: {
                if (root.isReady) root.closeApplet();
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeApplet()

            Rectangle {
                anchors.fill: parent
                color: Theme.withAlpha("#000000", 0.45)
                opacity: root.isReady ? 1.0 : 0.0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic }
                }
            }
        }

        // Modal
        Item {
            id: modalWrapper
            anchors.centerIn: parent
            width: 480
            height: 172

            scale: root.isReady ? 1.0 : 0.92
            opacity: root.isReady ? 1.0 : 0.0

            Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
            Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

            KeycapShadow {
                target: mainCard
                offset: 5
                radius: Theme.rCard
                z: -1
            }

            Rectangle {
                id: mainCard
                anchors.fill: parent
                radius: Theme.rCard
                border.color: Theme.lineOuter
                border.width: 2.0
                color: Theme.panel

                MouseArea {
                    anchors.fill: parent
                    propagateComposedEvents: false
                    onClicked: (mouse) => {}
                }

                // Header
                PanelHeader {
                    id: titlebar
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    icon: "󰐥"
                    accent: Theme.rose
                    title: "Power"
                    subtitle: {
                        var active = actionsModel.get(layout.activeIndex);
                        if (!active) return "Choose an action";
                        return ({ "Lock": "Lock the screen", "Logout": "End this Hyprland session", "Suspend": "Sleep and keep everything open", "Reboot": "Restart the computer", "Shutdown": "Turn the computer off" })[active.name] || active.name;
                    }
                    onCloseRequested: root.closeApplet()
                }

                // Content
                Rectangle {
                    id: contentCard
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    color: "transparent"

                    RowLayout {
                        id: layout
                        anchors.fill: parent
                        anchors.topMargin: Theme.spLg
                        anchors.bottomMargin: Theme.spLg
                        anchors.leftMargin: Theme.spLg
                        anchors.rightMargin: Theme.spLg
                        spacing: Theme.spMd

                        // Actions
                        ListModel {
                            id: actionsModel
                            ListElement { name: "Lock"; icon: "󰌾"; cmd: "lock" }
                            ListElement { name: "Logout"; icon: "󰍃"; cmd: "hyprctl dispatch 'hl.dsp.exit()'" }
                            ListElement { name: "Suspend"; icon: "󰤄"; cmd: "systemctl suspend" }
                            ListElement { name: "Reboot"; icon: "󰑓"; cmd: "systemctl reboot" }
                            ListElement { name: "Shutdown"; icon: "󰐥"; cmd: "systemctl poweroff" }
                        }

                        property int activeIndex: 0

                        function runSelected(cmd) {
                            if (cmd === "lock") {
                                AppState.lockOpen = true;
                                root.closeApplet();
                            } else {
                                Quickshell.execDetached(["sh", "-c", cmd]);
                                root.closeApplet();
                            }
                        }

                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Left) {
                                activeIndex = (activeIndex - 1 + repeater.count) % repeater.count;
                                repeater.itemAt(activeIndex).forceActiveFocus();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Right) {
                                activeIndex = (activeIndex + 1) % repeater.count;
                                repeater.itemAt(activeIndex).forceActiveFocus();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                var target = actionsModel.get(activeIndex);
                                layout.runSelected(target.cmd);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Escape) {
                                root.closeApplet();
                                event.accepted = true;
                            }
                        }

                        Component.onCompleted: {
                            layout.forceActiveFocus();
                        }

                        Repeater {
                            id: repeater
                            model: actionsModel
                            delegate: KeycapButton {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Theme.rCard
                                shadowOffset: 3
                                icon: model.icon
                                iconSize: 22
                                text: model.name === "Shutdown" ? "Shut down" : (model.name === "Logout" ? "Log out" : model.name)
                                textSize: Theme.fsSmall
                                horizontal: false
                                spacing: 6
                                active: (index === layout.activeIndex)
                                color: Theme.base
                                hoverColor: {
                                    if (index === 0) return Theme.lavender;
                                    if (index === 1) return Theme.mint;
                                    if (index === 2) return Theme.peach;
                                    if (index === 3) return Theme.lavender;
                                    return Theme.rose;
                                }
                                activeColor: hoverColor
                                onClicked: {
                                    layout.runSelected(model.cmd);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
