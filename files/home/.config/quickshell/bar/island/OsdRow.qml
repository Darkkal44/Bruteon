import QtQuick
import QtQuick.Controls
import Quickshell
import "../../components"
import "../../services"

// Root
Row {
    id: compactOsdContainer
    anchors.left: parent.left
    anchors.leftMargin: 52
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.spMd
    opacity: host.displayedHudOwner === "osd" ? host.hudContentOpacity * host.compactOpacity : 0.0
    scale: host.hudContentScale * (0.94 + 0.06 * host.compactOpacity)
    visible: opacity > 0.0
    transform: Translate { y: host.hudContentY }

    // Config
    required property var host
    required property var osd


    // Volume
    Row {
        id: volumeBlock
        spacing: Theme.spSm
        anchors.verticalCenter: parent.verticalCenter

        property bool isActive: osd.volumeActive
        width: isActive ? (volIcon.implicitWidth + spacing + host.osdBarWidth) : 0
        opacity: isActive ? 1.0 : 0.0
        scale: isActive ? 1.0 : 0.90
        visible: width > 0

        Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

        Text {
            id: volIcon
            text: osd.getVolumeIcon()
            font.family: Theme.font
            font.pixelSize: 14
            color: osd.isMuted ? Theme.rose : Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            width: host.osdBarWidth
            height: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Qt.rgba(0, 0, 0, Theme.isDark ? 0.32 : 0.12)
                border.color: Theme.line
                border.width: 1.0

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 1.0
                    width: Math.max(0, (parent.width - 2.0) * (osd.isMuted ? 0.0 : osd.volumeLevel))
                    radius: 3
                    color: Theme.ink

                    Behavior on width {
                        NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }

    // Microphone
    Row {
        id: micBlock
        spacing: Theme.spSm
        anchors.verticalCenter: parent.verticalCenter

        property bool isActive: osd.micOsdActive
        width: isActive ? (micIcon.implicitWidth + spacing + host.osdBarWidth) : 0
        opacity: isActive ? 1.0 : 0.0
        scale: isActive ? 1.0 : 0.90
        visible: width > 0

        Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

        Text {
            id: micIcon
            text: osd.getMicIcon()
            font.family: Theme.font
            font.pixelSize: 14
            color: osd.micMuted ? Theme.rose : Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            width: host.osdBarWidth
            height: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Qt.rgba(0, 0, 0, Theme.isDark ? 0.32 : 0.12)
                border.color: Theme.line
                border.width: 1.0

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 1.0
                    width: Math.max(0, (parent.width - 2.0) * (osd.micMuted ? 0.0 : osd.micLevel))
                    radius: 3
                    color: Theme.ink

                    Behavior on width {
                        NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }

    // Brightness
    Row {
        id: brightnessBlock
        spacing: Theme.spSm
        anchors.verticalCenter: parent.verticalCenter

        property bool isActive: osd.brightnessActive
        width: isActive ? (brightIcon.implicitWidth + spacing + host.osdBarWidth) : 0
        opacity: isActive ? 1.0 : 0.0
        scale: isActive ? 1.0 : 0.90
        visible: width > 0

        Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

        Text {
            id: brightIcon
            text: osd.getBrightnessIcon()
            font.family: Theme.font
            font.pixelSize: 14
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            width: host.osdBarWidth
            height: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Qt.rgba(0, 0, 0, Theme.isDark ? 0.32 : 0.12)
                border.color: Theme.line
                border.width: 1.0

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 1.0
                    width: Math.max(0, (parent.width - 2.0) * (osd.currentBrightness / osd.maxBrightness))
                    radius: 3
                    color: Theme.ink

                    Behavior on width {
                        NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }
}
