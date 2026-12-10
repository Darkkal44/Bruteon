import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.components
import qs.services

// Root
Item {
    id: expandedRoot
    anchors.fill: parent
    anchors.margins: Theme.spXl

    // Media
    property var media: null

    // Reveal
    property bool active: false
    property real artFromX: 0
    property real artFromY: 0
    property real textFromX: 0
    property bool lyricsOpen: false
    signal lyricsToggled()
    signal fullscreenRequested()
    readonly property real cs: Math.max(0.15, parent ? parent.scale : 1)
    property real reveal: 1.0

    function st(a, b) { return Math.max(0, Math.min(1, (reveal - a) / (b - a))); }
    function outCubic(t) { return 1 - Math.pow(1 - t, 3); }
    function rise(a) { return outCubic(st(a, a + 0.5)); }
    readonly property bool settling: reveal < 1.0

    onActiveChanged: {
        if (active) {
            revealAnim.stop();
            reveal = 0.0;
            revealAnim.start();
        }
    }

    NumberAnimation {
        id: revealAnim
        target: expandedRoot
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: 440
        easing.type: Easing.Linear
    }

    // Track swap
    TrackSwap {
        id: swap
        media: expandedRoot.media
        onScreen: expandedRoot.parent && expandedRoot.parent.opacity > 0.6
    }

    // Art
    Item {
        id: albumArtWrapper
        width: 116
        height: 116
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        opacity: swap.artOpacity * expandedRoot.outCubic(expandedRoot.st(0.0, 0.12))
        scale: swap.artScale * (0.25 + 0.75 * expandedRoot.outCubic(expandedRoot.st(0.0, 0.6)))
        transform: Translate {
            x: swap.artX + (1 - expandedRoot.outCubic(expandedRoot.st(0.0, 0.6))) * (expandedRoot.artFromX / expandedRoot.cs - (albumArtWrapper.x + albumArtWrapper.width / 2 - expandedRoot.width / 2))
            y: (1 - expandedRoot.outCubic(expandedRoot.st(0.0, 0.6))) * (expandedRoot.artFromY / expandedRoot.cs)
        }

        KeycapShadow {
            offset: 3
            radius: Theme.rCard
        }

        Item {
            anchors.fill: parent

            layer.enabled: !Theme.software
            layer.smooth: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: albumArtWrapper.width
                    height: albumArtWrapper.height
                    radius: Theme.rCard
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.base
                visible: swap.shownArt === ""
            }

            Image {
                id: albumArtImg
                anchors.fill: parent
                source: swap.shownArt
                sourceSize: Qt.size(512, 512)
                fillMode: Image.PreserveAspectCrop
                visible: swap.shownArt !== ""
                smooth: true
                antialiasing: true
            }

            Text {
                text: "󰝚"
                font.family: Theme.font
                font.pixelSize: 28
                color: Theme.ink
                anchors.centerIn: parent
                visible: swap.shownArt === ""
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.rCard
            color: "transparent"
            border.color: Theme.line
            border.width: 1.5
        }
    }

    // Corner keys
    Item {
        width: 64
        height: 30
        anchors.right: parent.right
        anchors.rightMargin: -4
        anchors.top: parent.top
        opacity: expandedRoot.rise(0.28)
        transform: Translate { y: (1 - expandedRoot.rise(0.28)) * 8 }
        layer.enabled: expandedRoot.settling
        layer.smooth: true

        // Lyrics button
        KeycapButton {
            id: lyricsBtn
            width: 26; height: 26
            x: 34
            radius: Theme.rChip
            shadowOffset: 2
            icon: "󰝗"
            iconSize: 13
            active: expandedRoot.lyricsOpen
            color: Theme.base
            activeColor: Theme.peach
            hoverColor: Theme.rose
            onClicked: expandedRoot.lyricsToggled()
        }

        // Fullscreen button
        KeycapButton {
            width: 26; height: 26
            x: 0
            radius: Theme.rChip
            shadowOffset: 2
            icon: "󰊓"
            iconSize: 13
            color: Theme.base
            hoverColor: Theme.rose
            onClicked: expandedRoot.fullscreenRequested()
        }
    }

    // Info
    Column {
        id: rightContent
        anchors.left: albumArtWrapper.right
        anchors.leftMargin: Theme.spLg
        anchors.right: parent.right
        anchors.rightMargin: 0
        anchors.verticalCenter: albumArtWrapper.verticalCenter
        spacing: Theme.spSm

        opacity: expandedRoot.opacity
        transform: Translate {
            x: expandedRoot.opacity > 0.5 ? 0 : 8
            Behavior on x { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
        }

        // Typography
        Column {
            id: typoCol
            width: parent.width - 64
            spacing: 2
            opacity: swap.txOpacity * expandedRoot.outCubic(expandedRoot.st(0.0, 0.18))
            transformOrigin: Item.Left
            scale: 0.84 + 0.16 * expandedRoot.outCubic(expandedRoot.st(0.0, 0.6))
            transform: Translate {
                x: swap.txX + (1 - expandedRoot.outCubic(expandedRoot.st(0.0, 0.6))) * (expandedRoot.textFromX / expandedRoot.cs - (rightContent.x - expandedRoot.width / 2))
                y: (1 - expandedRoot.outCubic(expandedRoot.st(0.0, 0.6))) * (-(rightContent.y + typoCol.height / 2 - expandedRoot.height / 2))
            }

            Text {
                width: parent.width
                text: swap.shownTitle
                font.family: Theme.fontMedium
                font.bold: true
                font.pixelSize: Theme.fsTitle
                color: Theme.ink
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: expandedRoot.media && expandedRoot.media.sourceFlash ? expandedRoot.media.sourceLabel : swap.shownArtist
                font.family: Theme.font
                font.pixelSize: Theme.fsSmall
                font.bold: false
                color: Theme.ink
                opacity: Theme.muted
                elide: Text.ElideRight
            }
        }

        // Progress
        Item {
            id: progressSection
            width: parent.width
            height: 24
            opacity: expandedRoot.rise(0.3)
            transform: Translate { y: (1 - expandedRoot.rise(0.3)) * 8 }
            layer.enabled: expandedRoot.settling
            layer.smooth: true

            property bool isHovered: progressArea.containsMouse

            Row {
                anchors.fill: parent
                spacing: Theme.spXs

                Repeater {
                    model: 20
                    delegate: Item {
                        width: (parent.width - 19 * Theme.spXs) / 20
                        height: parent.height

                        Rectangle {
                            width: parent.width
                            height: {
                                var heights = (media && media.barHeights && media.barHeights.length > index) ? media.barHeights[index] : 0;
                                var v = Math.max(0, Math.min(1, heights));
                                return 4 + 20 * Math.pow(v, 0.7);
                            }
                            radius: width / 2
                            antialiasing: true
                            anchors.verticalCenter: parent.verticalCenter
                            color: (index / 20.0 <= (media ? media.progressRatio : 0.0)) ? Theme.ink : Theme.outline
                            opacity: (index / 20.0 <= (media ? media.progressRatio : 0.0)) ? 1.0 : (progressSection.isHovered ? 0.7 : 0.5)

                            Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        }
                    }
                }
            }

            MouseArea {
                id: progressArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                function handlePosition(mouse) {
                    if (!media || media.length <= 0) return;
                    var ratio = Math.max(0.0, Math.min(1.0, mouse.x / progressSection.width));
                    media.setPosition(ratio * media.length);
                }

                onPressed: (mouse) => handlePosition(mouse)
                onPositionChanged: (mouse) => { if (pressed) handlePosition(mouse); }
            }
        }

        // Controls
        Item {
            width: parent.width
            height: 36
            opacity: expandedRoot.rise(0.38)
            transform: Translate { y: (1 - expandedRoot.rise(0.38)) * 8 }
            layer.enabled: expandedRoot.settling
            layer.smooth: true

            Text {
                text: media ? media.positionStr : "0:00"
                font.features: ({ "tnum": 1 })
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsSmall
                color: Theme.ink
                opacity: 0.70
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            // Control buttons
            Row {
                id: controlButtons
                anchors.centerIn: parent
                spacing: Theme.spSm

                KeycapButton {
                    width: 32; height: 32
                    radius: Theme.rChip
                    shadowOffset: 2
                    icon: "󰒮"
                    iconSize: 13
                    color: Theme.base
                    hoverColor: Theme.rose
                    onClicked: if (media) media.previous()
                }

                KeycapButton {
                    width: 32; height: 32
                    radius: Theme.rChip
                    shadowOffset: 2
                    icon: (media && media.isPlaying) ? "󰏤" : "󰐊"
                    iconSize: 14
                    color: Theme.base
                    hoverColor: Theme.rose
                    onClicked: if (media) media.togglePlaying()
                }

                KeycapButton {
                    width: 32; height: 32
                    radius: Theme.rChip
                    shadowOffset: 2
                    icon: "󰒭"
                    iconSize: 13
                    color: Theme.base
                    hoverColor: Theme.rose
                    onClicked: if (media) media.next()
                }
            }

            Text {
                text: media ? media.lengthStr : "0:00"
                font.features: ({ "tnum": 1 })
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsSmall
                color: Theme.ink
                opacity: 0.70
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
