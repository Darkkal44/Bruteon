import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import "../components"
import "../bar"
import "../services"

Scope {
    id: root

    // Motion
    property real prog: AppState.nowPlayingOpen ? 1 : 0
    Behavior on prog {
        NumberAnimation { duration: AppState.nowPlayingOpen ? 420 : 260; easing.type: Easing.OutCubic }
    }

    function close() { AppState.nowPlayingOpen = false; }
    function outBack(t) { var c1 = 1.5; return 1 + (c1 + 1) * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2); }

    PanelWindow {
        id: win
        visible: root.prog > 0.001
        focusable: AppState.nowPlayingOpen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: AppState.nowPlayingOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }

        TrackSwap {
            id: swap
            media: MediaService
            onScreen: AppState.nowPlayingOpen
        }

        FocusScope {
            id: scope
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.close()
            Keys.onSpacePressed: MediaService.togglePlaying()
            Keys.onLeftPressed: MediaService.previous()
            Keys.onRightPressed: MediaService.next()

            Connections {
                target: AppState
                function onNowPlayingOpenChanged() { if (AppState.nowPlayingOpen) scope.forceActiveFocus(); }
            }

            // Backdrop
            Item {
                id: backdrop
                anchors.fill: parent
                opacity: root.prog

                Rectangle { anchors.fill: parent; color: Theme.base }

                Image {
                    id: bgImg
                    anchors.fill: parent
                    source: MediaService.artUrl
                    sourceSize: Qt.size(256, 256)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                }

                FastBlur {
                    anchors.fill: bgImg
                    source: bgImg
                    radius: 90
                    cached: true
                    opacity: bgImg.status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.withAlpha(Theme.base, 0.55) }
                        GradientStop { position: 1.0; color: Theme.withAlpha(Theme.base, 0.85) }
                    }
                }

                MouseArea { anchors.fill: parent; onClicked: scope.forceActiveFocus() }
            }

            // Content
            Item {
                id: stage
                anchors.fill: parent
                opacity: Math.min(1, root.prog * 1.6)
                scale: 0.97 + 0.03 * root.prog
                transformOrigin: Item.Center

                readonly property real sw: width
                readonly property real sh: height
                readonly property real colW: Math.max(300, Math.min(sw * 0.3, sh * 0.4, 440))
                readonly property real lyrW: Math.max(300, Math.min(sw * 0.4, 620))
                readonly property real gap: Math.max(40, Math.min(sw * 0.06, 96))
                readonly property bool showLyrics: LyricsService.state === "ok"
                readonly property real artSize: colW
                property real leftX: showLyrics ? (sw - (colW + gap + lyrW)) / 2 : (sw - colW) / 2
                Behavior on leftX { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }

                KeycapButton {
                    width: 38; height: 38
                    anchors.right: parent.right
                    anchors.rightMargin: 28
                    y: 22
                    radius: Theme.rCard
                    shadowOffset: 2
                    icon: "󰅖"
                    iconSize: 16
                    color: Theme.base
                    hoverColor: Theme.rose
                    onClicked: root.close()
                }

                // Player column
                Column {
                    id: leftCol
                    x: stage.leftX
                    width: stage.colW
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    // Art
                    Item {
                        id: artBox
                        width: stage.artSize
                        height: stage.artSize
                        anchors.horizontalCenter: undefined
                        x: 0
                        opacity: swap.artOpacity
                        scale: swap.artScale * (0.9 + 0.1 * root.outBack(root.prog))
                        transform: Translate { x: swap.artX }

                        KeycapShadow { offset: 6; radius: 22 }

                        Item {
                            anchors.fill: parent
                            layer.enabled: !Theme.software
                            layer.smooth: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle { width: artBox.width; height: artBox.height; radius: 22 }
                            }
                            Rectangle { anchors.fill: parent; color: Theme.base }
                            Image {
                                anchors.fill: parent
                                source: swap.shownArt
                                sourceSize: Qt.size(768, 768)
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                                visible: swap.shownArt !== ""
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "󰽚"
                                font.family: Theme.font
                                font.pixelSize: 64
                                color: Theme.ink
                                visible: swap.shownArt === ""
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 22
                            color: "transparent"
                            border.color: Theme.lineOuter
                            border.width: 2.5
                        }
                    }

                    Item { width: 1; height: 24 }

                    // Details
                    Column {
                        width: parent.width
                        spacing: Theme.spXs
                        opacity: swap.txOpacity
                        transform: Translate { x: swap.txX }

                        Text {
                            width: parent.width
                            text: swap.shownTitle || "Nothing playing"
                            font.family: Theme.fontMedium
                            font.bold: true
                            font.pixelSize: Math.max(20, Math.min(30, stage.sh * 0.036))
                            color: Theme.ink
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            lineHeight: 0.95
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            width: parent.width
                            text: swap.shownArtist
                            font.family: Theme.font
                            font.bold: true
                            font.pixelSize: Math.max(13, Math.min(18, stage.sh * 0.024))
                            color: Theme.ink
                            opacity: 0.6
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    Item { width: 1; height: 28 }

                    // Progress
                    Item {
                        id: seek
                        width: parent.width
                        height: 38
                        property bool dragging: false
                        property real dragRatio: 0
                        readonly property real ratio: dragging ? dragRatio : MediaService.progressRatio
                        readonly property bool hov: seekArea.containsMouse

                        Row {
                            anchors.fill: parent
                            spacing: Theme.spXs
                            Repeater {
                                model: 24
                                delegate: Item {
                                    width: (seek.width - 23 * 4) / 24
                                    height: seek.height
                                    Rectangle {
                                        width: parent.width
                                        height: {
                                            var b = MediaService.barHeights;
                                            var v = (b && b.length > 0) ? b[Math.floor(index * b.length / 24)] : 0;
                                            v = Math.max(0, Math.min(1, v));
                                            return Math.max(width, 5 + 33 * Math.pow(v, 0.7));
                                        }
                                        radius: width / 2
                                        antialiasing: true
                                        anchors.verticalCenter: parent.verticalCenter
                                        readonly property bool done: index / 24.0 <= seek.ratio
                                        color: done ? Theme.ink : Theme.outline
                                        opacity: done ? 1.0 : (seek.hov ? 0.7 : 0.5)
                                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: seekArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            function ratioAt(m) { return Math.max(0, Math.min(1, m.x / seek.width)); }
                            onPressed: (m) => { seek.dragging = true; seek.dragRatio = ratioAt(m); }
                            onPositionChanged: (m) => { if (pressed) seek.dragRatio = ratioAt(m); }
                            onReleased: (m) => {
                                if (MediaService.length > 0) MediaService.setPosition(seek.dragRatio * MediaService.length);
                                seek.dragging = false;
                            }
                            onCanceled: seek.dragging = false
                        }
                    }

                    // Times
                    Item {
                        width: parent.width
                        height: 22
                        Text { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: seek.dragging ? MediaService.formatTime(seek.dragRatio * MediaService.length) : MediaService.positionStr; font.features: ({ "tnum": 1 }); font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsTitle; color: Theme.ink; opacity: 0.7 }
                        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: MediaService.lengthStr; font.features: ({ "tnum": 1 }); font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsTitle; color: Theme.ink; opacity: 0.7 }
                    }

                    Item { width: 1; height: 20 }

                    // Controls
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Theme.spMd

                        KeycapButton {
                            width: 60; height: 60; radius: Theme.rPanel; shadowOffset: 3
                            icon: "󰒮"; iconSize: 28
                            color: Theme.base; hoverColor: Theme.rose
                            onClicked: MediaService.previous()
                        }
                        KeycapButton {
                            width: 60; height: 60; radius: Theme.rPanel; shadowOffset: 3
                            icon: MediaService.isPlaying ? "󰏤" : "󰐊"; iconSize: 28
                            color: Theme.base; hoverColor: Theme.rose
                            onClicked: MediaService.togglePlaying()
                        }
                        KeycapButton {
                            width: 60; height: 60; radius: Theme.rPanel; shadowOffset: 3
                            icon: "󰒭"; iconSize: 28
                            color: Theme.base; hoverColor: Theme.rose
                            onClicked: MediaService.next()
                        }
                    }
                }

                // Lyrics
                LyricsView {
                    id: lyr
                    x: stage.leftX + stage.colW + stage.gap
                    width: stage.lyrW
                    height: stage.sh * 0.74
                    anchors.verticalCenter: parent.verticalCenter
                    fontSize: Math.max(22, Math.min(34, stage.sh * 0.044))
                    align: Text.AlignHCenter
                    lineGap: 20
                    opacity: stage.showLyrics ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Theme.durSlow } }
                }
            }
        }
    }
}
