import QtQuick
import QtQuick.Controls
import Quickshell
import "../../components"
import "../../services"

// Root
Item {
    id: islandStatus
    readonly property real baseW: host.anyRightPillActive ? (rightPillsContentRow.implicitWidth + 24) : 0
    property real act: host.anyRightPillActive ? 1.0 : 0.0
    readonly property real fade: springW > 1 ? Math.min(1, width / (springW * 0.4)) : 0
    property real springW: baseW
    width: springW * (1 - host.statusHide)
    height: 44
    opacity: act * fade
    scale: 0.85 + 0.15 * act
    visible: opacity > 0.0

    // Config
    required property var host
    required property var osd


    Behavior on springW { SpringAnimation { spring: host.springK; damping: host.springDamp; epsilon: 0.25 } }
    Behavior on act { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

    // Tuck
    Item {
        id: tuck
        anchors.right: parent.right
        anchors.top: parent.top
        width: islandStatus.baseW
        height: parent.height

    // Shadow
    KeycapShadow {
        target: islandStatusBody
        offset: 3
        radius: Theme.rCard
        z: -1
    }

    // Body
    Rectangle {
        id: islandStatusBody
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.lineOuter
        border.width: 2.0
        clip: true

        Row {
            id: rightPillsContentRow
            anchors.centerIn: parent
            spacing: Theme.spSm

            // Recording
            PrivacyKey {
                active: host.rightRecActive
                compact: host.smoothMusicActive
                icon: "󰑊"
                label: osd.formatDuration(osd.recordingDuration)
                tint: Theme.rose
                announce: true
                sticky: true
                onClicked: Quickshell.execDetached(["pkill", "-SIGINT", "-f", "gpu-screen-recorder -w (screen|region)"])
            }

            // Password
            PrivacyKey {
                active: host.rightAuthActive
                compact: host.smoothMusicActive
                icon: IslandService.authKind === "input" ? "󰌌" : "󰌾"
                label: IslandService.authKind === "input" ? "Input" : "Password"
                tint: Theme.rose
                announce: true
                sticky: true
                onClicked: IslandService.focusWindow(IslandService.authWindow)
            }

            // Battery
            PrivacyKey {
                active: host.rightBatActive
                compact: host.smoothMusicActive
                icon: IslandService.batteryIcon(IslandService.battery, false)
                label: IslandService.battery + "%"
                tint: Theme.rose
                announce: true
                sticky: true
                onClicked: announce = !announce
            }

            // Download
            PrivacyKey {
                active: host.rightDlActive
                compact: host.smoothMusicActive
                icon: "󰇚"
                label: IslandService.downloadLabel
                progress: IslandService.downloadRatio
                tint: Theme.lavender
                announce: true
                sticky: true
                onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/Downloads"])
            }

            // Camera
            PrivacyKey {
                active: host.rightCamActive
                compact: host.smoothMusicActive
                icon: "󰄀"
                label: PrivacyService.cameraApp
                tint: Theme.rose
                onClicked: announce = !announce
            }

            // Microphone
            PrivacyKey {
                active: host.rightMicActive
                compact: host.smoothMusicActive
                muted: PrivacyService.micMuted
                icon: PrivacyService.micMuted ? "󰍭" : "󰍬"
                label: PrivacyService.micMuted ? "Muted" : PrivacyService.micApp
                tint: Theme.peach
                onClicked: PrivacyService.toggleMic()
            }

            // Updates
            Item {
                id: rightUpdatesBtn
                readonly property bool busy: IslandService.upgrading
                width: host.rightUpdateActive ? (busy && host.smoothMusicActive ? 44 : Math.max(28, updatesContent.implicitWidth + 16)) : 0
                height: 28
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter

                scale: host.rightUpdateActive ? 1.0 : 0.8
                opacity: host.rightUpdateActive ? 1.0 : 0.0

                Behavior on width { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rChip
                }

                Rectangle {
                    id: fill28
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: rightUpdatesBtn.busy ? Theme.container : Theme.peach
                    clip: true
                    border.color: Theme.line
                    border.width: 1.5

                    // Progress
                    Rectangle {
                        id: meter
                        x: 7
                        y: parent.height - 8
                        width: parent.width - 14
                        height: 4
                        radius: 2
                        visible: rightUpdatesBtn.busy
                        color: Theme.withAlpha(Theme.ink, 0.16)
                        readonly property bool waiting: IslandService.upgradeRatio === 0
                        readonly property color tone: Theme.isDark ? Theme.peach : Theme.ink

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            visible: !meter.waiting
                            width: Math.max(height, parent.width * IslandService.upgradeRatio)
                            color: meter.tone
                            Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
                        }

                        // Sweep
                        Rectangle {
                            id: sweep
                            width: Math.max(8, meter.width * 0.3)
                            height: parent.height
                            radius: parent.radius
                            visible: rightUpdatesBtn.busy && meter.waiting
                            color: meter.tone

                            SequentialAnimation on x {
                                running: sweep.visible
                                loops: Animation.Infinite
                                NumberAnimation { from: 0; to: meter.width - sweep.width; duration: 800; easing.type: Easing.InOutSine }
                                NumberAnimation { from: meter.width - sweep.width; to: 0; duration: 800; easing.type: Easing.InOutSine }
                            }
                        }
                    }

                    Row {
                        id: updatesContent
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: rightUpdatesBtn.busy ? -3 : 0
                        spacing: 6

                        Text {
                            text: "\u{f03d6}"
                            visible: !(rightUpdatesBtn.busy && host.smoothMusicActive && IslandService.upgradeRatio > 0)
                            font.family: Theme.font
                            font.pixelSize: Theme.fsTitle
                            color: Theme.textOn(fill28.color)
                            anchors.verticalCenter: parent.verticalCenter

                            rotation: rightUpdatesMouse.containsMouse ? -15 : 0
                            Behavior on rotation { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                        }

                        Text {
                            text: {
                                if (!rightUpdatesBtn.busy) return (osd.pacmanUpdates + osd.aurUpdates).toString();
                                if (!host.smoothMusicActive) return IslandService.upgradeLabel;
                                return IslandService.upgradeRatio > 0 ? Math.floor(IslandService.upgradeRatio * 100) + "%" : "";
                            }
                            visible: text !== ""
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.textOn(fill28.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                MouseArea {
                    id: rightUpdatesMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (rightUpdatesBtn.busy) {
                            IslandService.focusWindow(IslandService.upgradeWindow);
                            return;
                        }
                        var term = Quickshell.env("TERMINAL") || "alacritty";
                        Quickshell.execDetached([term, "-e", "sh", "-c", "yay || { printf '\\nFailed. Press Enter to close. '; read -r _; }"]);
                        osd.dismissUpdates();
                    }
                }
            }

            // Pomodoro
            Item {
                id: rightPomoBtn
                width: host.rightPomoActive ? Math.max(28, pomoContent.implicitWidth + 16) : 0
                height: 28
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter

                scale: host.rightPomoActive ? 1.0 : 0.8
                opacity: host.rightPomoActive ? 1.0 : 0.0

                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rChip
                }

                Rectangle {
                    id: fill29
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: Theme.mint
                    border.color: Theme.line
                    border.width: 1.5

                    transform: Translate {
                        x: rightPomoMouse.pressed ? 2 : (rightPomoMouse.containsMouse ? -1 : 0)
                        y: rightPomoMouse.pressed ? 2 : (rightPomoMouse.containsMouse ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                    }

                    Row {
                        id: pomoContent
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "󱎫"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(fill29.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: {
                                var min = Math.floor(host.localPomoTimeLeft / 60);
                                var sec = host.localPomoTimeLeft % 60;
                                return (min < 10 ? "0" : "") + min + ":" + (sec < 10 ? "0" : "") + sec;
                            }
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.textOn(fill29.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                MouseArea {
                    id: rightPomoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        AppState.tasksOpen = !AppState.tasksOpen;
                    }
                }
            }

            // Stopwatch
            Item {
                id: rightSwBtn
                width: host.rightSwActive ? Math.max(28, swContent.implicitWidth + 16) : 0
                height: 28
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter

                scale: host.rightSwActive ? 1.0 : 0.8
                opacity: host.rightSwActive ? 1.0 : 0.0

                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rChip
                }

                Rectangle {
                    id: fill30
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: Theme.lavender
                    border.color: Theme.line
                    border.width: 1.5

                    transform: Translate {
                        x: rightSwMouse.pressed ? 2 : (rightSwMouse.containsMouse ? -1 : 0)
                        y: rightSwMouse.pressed ? 2 : (rightSwMouse.containsMouse ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                    }

                    Row {
                        id: swContent
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "󰚗"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(fill30.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: {
                                var min = Math.floor(host.localPomoSwMs / 60000);
                                var sec = Math.floor((host.localPomoSwMs % 60000) / 1000);
                                return (min < 10 ? "0" : "") + min + ":" + (sec < 10 ? "0" : "") + sec;
                            }
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.textOn(fill30.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                MouseArea {
                    id: rightSwMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        AppState.tasksOpen = !AppState.tasksOpen;
                    }
                }
            }

            // Clipboard
            Item {
                id: rightClipBtn
                width: host.rightClipActive ? Math.max(28, clipContent.implicitWidth + 16) : 0
                height: 28
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter

                scale: host.rightClipActive ? 1.0 : 0.8
                opacity: host.rightClipActive ? 1.0 : 0.0

                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rChip
                }

                Rectangle {
                    id: fill31
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: Theme.mint
                    border.color: Theme.line
                    border.width: 1.5

                    Row {
                        id: clipContent
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "󰦨"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(fill31.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "Copied!"
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.textOn(fill31.color)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !host.smoothMusicActive
                        }
                    }
                }
            }

            // Screenshot
            Item {
                id: rightScreenshotBtn
                width: host.rightScreenshotActive ? Math.max(28, screenshotContent.implicitWidth + 16) : 0
                height: 28
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter

                scale: host.rightScreenshotActive ? 1.0 : 0.8
                opacity: host.rightScreenshotActive ? 1.0 : 0.0

                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rChip
                }

                Rectangle {
                    id: fill32
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: Theme.rose
                    border.color: Theme.line
                    border.width: 1.5

                    Row {
                        id: screenshotContent
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "󰹑"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(fill32.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "Captured!"
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.textOn(fill32.color)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !host.smoothMusicActive
                        }
                    }
                }
            }

            // Modifiers
            Item {
                id: rightModifierBtn
                width: host.rightModifierActive ? (host.smoothMusicActive ? 28 : (modifierContent.implicitWidth + 16)) : 0
                height: 28
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter

                scale: host.rightModifierActive ? 1.0 : 0.8
                opacity: host.rightModifierActive ? 1.0 : 0.0

                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rChip
                }

                Rectangle {
                    id: fill33
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: osd.modifierState === "ON" ? Theme.lavender : Theme.container
                    border.color: Theme.line
                    border.width: 1.5

                    Row {
                        id: modifierContent
                        anchors.centerIn: parent
                        spacing: host.smoothMusicActive ? 0 : 6

                        Text {
                            text: osd.modifierLabel === "Caps Lock" ? "󰘳" : "󰎦"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(fill33.color)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: osd.modifierLabel + ": " + osd.modifierState
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.textOn(fill33.color)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !host.smoothMusicActive
                        }
                    }
                }
            }
        }
    }
    }
}
