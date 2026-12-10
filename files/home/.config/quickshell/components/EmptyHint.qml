import QtQuick
import qs.services

// Root
Item {
    id: hint

    // Config
    property string icon: "󰋗"
    property string title: ""
    property string body: ""
    property color accent: Theme.container
    property bool busy: false
    property string actionText: ""
    property string actionIcon: ""
    property real maxTextWidth: 260
    signal action()

    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight

    Column {
        id: col
        anchors.centerIn: parent
        spacing: Theme.spSm

        // Badge
        Item {
            id: badgeWrap
            width: 52; height: 52
            anchors.horizontalCenter: parent.horizontalCenter

            property real bob: 0
            SequentialAnimation on bob {
                running: hint.visible
                loops: Animation.Infinite
                NumberAnimation { to: -3; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 1400; easing.type: Easing.InOutSine }
            }
            transform: Translate { y: badgeWrap.bob }

            KeycapShadow {
                target: badge
                offset: 3
                radius: Theme.rCard
            }

            Rectangle {
                id: badge
                anchors.fill: parent
                radius: Theme.rCard
                color: hint.accent
                border.color: Theme.line
                border.width: 1.5

                Text {
                    anchors.centerIn: parent
                    visible: !hint.busy
                    text: hint.icon
                    font.family: Theme.font
                    font.pixelSize: 24
                    color: Theme.textOn(badge.color)
                }

                // Dots
                Row {
                    anchors.centerIn: parent
                    spacing: 5
                    visible: hint.busy
                    Repeater {
                        model: 3
                        Rectangle {
                            required property int index
                            width: 6; height: 6; radius: 3
                            color: Theme.textOn(badge.color)
                            opacity: 0.3
                            SequentialAnimation on opacity {
                                running: hint.busy && hint.visible
                                loops: Animation.Infinite
                                PauseAnimation { duration: index * 160 }
                                NumberAnimation { to: 1; duration: 320 }
                                NumberAnimation { to: 0.3; duration: 320 }
                                PauseAnimation { duration: (2 - index) * 160 }
                            }
                        }
                    }
                }
            }
        }

        Item { width: 1; height: 2 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, hint.maxTextWidth)
            horizontalAlignment: Text.AlignHCenter
            text: hint.title
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsTitle
            color: Theme.ink
            elide: Text.ElideRight
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, hint.maxTextWidth)
            visible: hint.body !== ""
            horizontalAlignment: Text.AlignHCenter
            text: hint.body
            font.family: Theme.fontMedium; font.weight: Font.Medium
            font.pixelSize: Theme.fsSmall
            color: Theme.ink
            opacity: Theme.muted
            wrapMode: Text.WordWrap
        }

        Item { width: 1; height: 2; visible: hint.actionText !== "" }

        KeycapButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: hint.actionText !== ""
            width: Math.max(96, implicitW + 28)
            height: 28
            radius: Theme.rChip
            shadowOffset: 2
            icon: hint.actionIcon
            text: hint.actionText
            iconSize: 12
            textSize: Theme.fsSmall
            color: Theme.peach
            onClicked: hint.action()
            readonly property real implicitW: hint.actionText.length * 7 + (hint.actionIcon !== "" ? 18 : 0)
        }
    }
}
