import QtQuick
import Quickshell
import "../../components"
import "../../services"

// Root
Item {
    id: quickLinks
    width: 300
    height: 84

    // Config
    required property var dash

    KeycapShadow {
        offset: 3
        radius: Theme.rCard
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.5

        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: Theme.spMd
            anchors.topMargin: 9
            text: "LINKS"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            color: Theme.ink
            opacity: Theme.muted
        }

        Text {
            id: hoverLabel
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: Theme.spMd
            anchors.topMargin: 9
            property string shown: ""
            text: shown
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            color: Theme.ink
            opacity: shown !== "" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            spacing: Theme.spSm

            Repeater {
                model: [
                    { icon: "󰊤", name: "GitHub", url: "https://github.com", color: Theme.base },
                    { icon: "", name: "Reddit", url: "https://reddit.com", color: Theme.peach },
                    { icon: "󰗃", name: "YouTube", url: "https://youtube.com", color: Theme.rose },
                    { icon: "", name: "WhatsApp", url: "https://web.whatsapp.com", color: Theme.mint },
                    { icon: "󰇮", name: "Gmail", url: "https://mail.google.com", color: Theme.on_primary_container },
                    { icon: "", name: "Twitch", url: "https://twitch.tv", color: Theme.lavender }
                ]

                delegate: KeycapButton {
                    required property var modelData
                    width: 38; height: 38
                    radius: Theme.rCard
                    shadowOffset: 2
                    icon: modelData.icon
                    iconSize: 16
                    color: modelData.color
                    onIsHoveredChanged: hoverLabel.shown = isHovered ? modelData.name : (hoverLabel.shown === modelData.name ? "" : hoverLabel.shown)
                    onClicked: {
                        dash.closePanel();
                        Qt.openUrlExternally(modelData.url);
                    }
                }
            }
        }
    }
}
