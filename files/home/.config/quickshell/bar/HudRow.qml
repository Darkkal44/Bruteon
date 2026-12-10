import QtQuick
import Qt5Compat.GraphicalEffects
import qs.services
import qs.components

// Root
Row {
    id: row

    // Config
    required property var host
    required property string owner
    property string icon: ""
    property color iconColor: Theme.ink
    property string title: ""
    property string subtitle: ""
    property bool art: true
    property bool clickable: false
    signal clicked()

    // Layout
    anchors.left: parent.left
    anchors.leftMargin: 52
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.spSm

    // Visibility
    opacity: host.displayedHudOwner === owner ? host.hudContentOpacity * host.compactOpacity : 0.0
    scale: host.hudContentScale * (0.94 + 0.06 * host.compactOpacity)
    visible: opacity > 0.0
    transform: Translate { y: row.host.hudContentY }

    // Keycap
    Item {
        width: 28
        height: 28
        anchors.verticalCenter: parent.verticalCenter

        KeycapShadow {
            offset: 2.5
            radius: Theme.rChip
            z: -1
        }

        Rectangle {
            id: face
            anchors.fill: parent
            radius: Theme.rChip
            color: Theme.base
            border.color: Theme.line
            border.width: 1.5
            clip: true

            transform: Translate {
                x: mouse.pressed ? 2 : (mouse.containsMouse ? -1 : 0)
                y: mouse.pressed ? 2 : (mouse.containsMouse ? -1 : 0)
                Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
            }

            // Artwork
            Item {
                id: thumb
                anchors.fill: parent
                visible: row.art && row.host.smoothMusicActive && MediaService.artUrl !== ""
                opacity: 0.50

                layer.enabled: !Theme.software
                layer.smooth: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: thumb.width
                        height: thumb.height
                        radius: Theme.rChip
                    }
                }

                Image {
                    anchors.fill: parent
                    source: MediaService.artUrl
                    sourceSize: Qt.size(512, 512)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.base
                    opacity: 0.40
                }
            }

            // Gloss
            Rectangle {
                anchors.fill: parent
                radius: Theme.rChip
                color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.06 : 0.45)
                visible: !row.art
            }

            Text {
                anchors.centerIn: parent
                text: row.icon
                font.family: Theme.font
                font.pixelSize: 14
                color: row.iconColor
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: row.clickable
            hoverEnabled: row.clickable
            cursorShape: row.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: row.clicked()
        }
    }

    // Labels
    Column {
        spacing: 2
        anchors.verticalCenter: parent.verticalCenter

        Text {
            text: row.title
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsBody
            color: Theme.ink
            elide: Text.ElideRight
        }

        Text {
            text: row.subtitle
            font.family: Theme.font
            font.pixelSize: Theme.fsSmall
            font.bold: false
            color: Theme.ink
            opacity: 0.72
        }
    }
}
