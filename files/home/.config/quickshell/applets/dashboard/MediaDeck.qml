import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../components"
import "../../services"

// Root
Item {
    id: mediaDeck
    width: 436
    height: 140

    // Config
    required property var dash

    // Track swap
    TrackSwap {
        id: swap
        media: MediaService
        onScreen: mediaDeck.visible && mediaDeck.opacity > 0.5
    }

    KeycapShadow {
        offset: 3
        radius: Theme.rCard
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line; border.width: 2.0

        Item {
            id: mediaBgWrapper
            anchors.fill: parent
            anchors.margins: 2.0
            visible: MediaService.hasPlayer
            opacity: 0.55
            Behavior on opacity { NumberAnimation { duration: Theme.durMed } }

            layer.enabled: !Theme.software
            layer.smooth: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: mediaBgWrapper.width
                    height: mediaBgWrapper.height
                    radius: 8.0
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.base
            }

            Image {
                id: mediaBlurSource
                anchors.fill: parent
                source: MediaService.artUrl
                sourceSize: Qt.size(512, 512)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                cache: true
                asynchronous: true
                visible: false
            }

            FastBlur {
                anchors.fill: parent
                source: mediaBlurSource
                radius: 48
                cached: true
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: Theme.base }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.spLg
            spacing: Theme.spLg

            Item {
                id: albumArtWrapper
                width: 112; height: 112
                opacity: swap.artOpacity
                scale: swap.artScale
                transform: Translate { x: swap.artX }
                Layout.alignment: Qt.AlignVCenter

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
                        visible: albumArtImg.status !== Image.Ready
                    }

                    Image {
                        id: albumArtImg
                        anchors.fill: parent
                        source: swap.shownArt
                        sourceSize: Qt.size(512, 512)
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        antialiasing: true
                        cache: true
                        asynchronous: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: swap.shownArt === ""
                        text: "󰝚"
                        font.family: Theme.font
                        font.pixelSize: 28
                        color: Theme.ink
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

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.spXs

                Text {
                    Layout.fillWidth: true
                    text: swap.shownTitle || "Nothing playing"
                    font.family: Theme.fontMedium
                    font.bold: true
                    font.pixelSize: Theme.fsTitle
                    color: Theme.ink
                    elide: Text.ElideRight
                    opacity: swap.txOpacity
                    transform: Translate { x: swap.txX }
                }

                Text {
                    Layout.fillWidth: true
                    text: swap.shownArtist
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsSmall
                    color: Theme.ink
                    opacity: 0.65 * swap.txOpacity
                    transform: Translate { x: swap.txX }
                    elide: Text.ElideRight
                }

                Item {
                    id: progressSection
                    Layout.fillWidth: true
                    Layout.preferredHeight: 20

                    property bool isHovered: progressArea.containsMouse

                    Row {
                        anchors.fill: parent
                        spacing: Theme.spXs

                        Repeater {
                            model: 20
                            delegate: Item {
                                width: (parent.width - 19 * Theme.spXs) / 20
                                height: parent.height

                                // Bar
                                Rectangle {
                                    width: parent.width
                                    height: {
                                        var barH = (MediaService.barHeights && MediaService.barHeights.length > index) ? MediaService.barHeights[index] : 0;
                                        return 4 + 16 * Math.pow(Math.max(0, Math.min(1, barH)), 0.7);
                                    }
                                    radius: width / 2
                                    antialiasing: true
                                    anchors.verticalCenter: parent.verticalCenter

                                    color: (index / 20.0 <= MediaService.progressRatio) ? Theme.ink : Theme.outline
                                    opacity: (index / 20.0 <= MediaService.progressRatio) ? 1.0 : (progressSection.isHovered ? 0.7 : 0.5)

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
                            if (!MediaService.hasPlayer || MediaService.length <= 0) return;
                            var ratio = Math.max(0.0, Math.min(1.0, mouse.x / progressSection.width));
                            MediaService.setPosition(ratio * MediaService.length);
                        }

                        onPressed: (mouse) => handlePosition(mouse)
                        onPositionChanged: (mouse) => { if (pressed) handlePosition(mouse); }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: MediaService.positionStr
                        font.features: ({ "tnum": 1 })
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.spMd

                        KeycapButton {
                            width: 28; height: 28
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.rChip
                            icon: "󰒮"
                            iconSize: 13
                            color: Theme.base
                            hoverColor: Theme.rose
                            onClicked: MediaService.previous()
                        }

                        KeycapButton {
                            width: 34; height: 34
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.rCard
                            icon: MediaService.isPlaying ? "󰏤" : "󰐊"
                            iconSize: 16
                            color: Theme.base
                            hoverColor: Theme.rose
                            onClicked: MediaService.togglePlaying()
                        }

                        KeycapButton {
                            width: 28; height: 28
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.rChip
                            icon: "󰒭"
                            iconSize: 13
                            color: Theme.base
                            hoverColor: Theme.rose
                            onClicked: MediaService.next()
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: MediaService.lengthStr
                        font.features: ({ "tnum": 1 })
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                    }
                }
            }
        }
    }
}
