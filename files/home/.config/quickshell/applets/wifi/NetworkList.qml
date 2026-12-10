import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
ScrollView {
    id: listScroll
    Layout.fillWidth: true
    Layout.fillHeight: true
    visible: panel.wifiEnabled
    opacity: panel.wifiEnabled ? 1.0 : 0.0
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    readonly property bool scrolling: (contentItem as Flickable)?.moving ?? false

    // Config
    required property var panel

    ScrollBar.vertical: ScrollBar {
        id: vBar
        policy: ScrollBar.AsNeeded
        parent: listScroll
        x: listScroll.width - width - 1
        y: listScroll.topPadding
        height: listScroll.availableHeight
        active: listScroll.scrolling || hovered || pressed
        width: 4

        contentItem: Rectangle {
            implicitWidth: 4
            radius: 2
            color: Theme.ink
            opacity: (listScroll.scrolling || vBar.active || vBar.hovered) ? 0.5 : 0.0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }
    }

    Behavior on opacity { NumberAnimation { duration: Theme.durMed } }

    ColumnLayout {
        width: listScroll.width - 8
        spacing: Theme.spSm

        // Header
        Text {
            Layout.topMargin: 4
            text: "SAVED NETWORKS"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsSmall
            font.letterSpacing: 0.6
            color: Theme.ink
            visible: panel.savedWifiList.length > 0
        }

        // Saved
        Repeater {
            model: panel.savedWifiList
            delegate: Item {
                id: savedCardWrapper
                Layout.fillWidth: true
                height: 52

                property var net: modelData
                property bool isHovered: cardMouse.containsMouse || (portalBtn && portalBtn.isHovered) || (forgetBtn && forgetBtn.isHovered) || (connectBtn && connectBtn.isHovered)

                KeycapShadow {
                    target: savedCard
                    offset: 2
                    radius: Theme.rCard
                    z: -1
                }

                Rectangle {
                    id: savedCard
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Theme.rCard
                    color: net.active ? Theme.mint : (savedCardWrapper.isHovered ? Theme.base : Theme.container)
                    border.color: Theme.line
                    border.width: 1.5
                    antialiasing: true

                    transform: Translate {
                        x: cardMouse.pressed ? 2 : (savedCardWrapper.isHovered ? -1 : 0)
                        y: cardMouse.pressed ? 2 : (savedCardWrapper.isHovered ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spMd
                        anchors.rightMargin: Theme.spMd
                        spacing: Theme.spSm

                        Rectangle {
                            width: 30; height: 30
                            radius: Theme.rChip
                            color: net.active ? Theme.base : Theme.container
                            border.color: Theme.line
                            border.width: 1.5
                            antialiasing: true

                            Text {
                                anchors.centerIn: parent
                                text: panel.getWifiIcon(net.signal, net.security)
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.bold: true
                                color: Theme.ink
                            }
                        }

                        ColumnLayout {
                            spacing: 1
                            Layout.fillWidth: true

                            Text {
                                text: net.ssid
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: Theme.textOn(savedCard.color)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: (net.active ? "Connected" : "Saved") + " • " + net.signal + "% • " + panel.band(net.freq)
                                font.family: Theme.font
                                font.pixelSize: Theme.fsCaption
                                color: Theme.textOn(savedCard.color)
                                opacity: net.active ? 1.0 : 0.6
                            }
                        }

                        // Actions
                        RowLayout {
                            spacing: 6

                            KeycapButton {
                                id: portalBtn
                                visible: net.active && (net.security === "" || net.security === "--")
                                width: 52; height: 26
                                radius: Theme.rChip
                                shadowOffset: 1.5
                                text: "Portal"
                                textSize: Theme.fsCaption
                                color: Theme.lavender
                                onClicked: panel.openCaptivePortal()
                            }

                            KeycapButton {
                                id: forgetBtn
                                width: 26; height: 26
                                radius: Theme.rChip
                                shadowOffset: 1.5
                                icon: "󰒓"
                                iconSize: 14
                                color: Theme.base
                                hoverColor: Theme.lavender
                                onClicked: panel.openDetails(net.ssid)
                            }

                            KeycapButton {
                                id: connectBtn
                                width: 76; height: 26
                                radius: Theme.rChip
                                shadowOffset: 1.5
                                text: net.active ? "Disconnect" : "Connect"
                                textSize: Theme.fsCaption
                                color: net.active ? Theme.rose : Theme.mint
                                onClicked: panel.triggerConnectFlow(net.ssid, net.security, net.active)
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        onClicked: panel.triggerConnectFlow(net.ssid, net.security, net.active)
                    }
                }
            }
        }

        // Header
        Text {
            Layout.topMargin: 4
            text: "DISCOVERED NETWORKS"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsSmall
            font.letterSpacing: 0.6
            color: Theme.ink
            visible: panel.discoveredWifiList.length > 0
        }

        // Discovered
        Repeater {
            model: panel.discoveredWifiList
            delegate: Item {
                id: discCardWrapper
                Layout.fillWidth: true
                height: 52

                property var dNet: modelData
                property bool isHovered: discRowMouse.containsMouse || (discConnectBtn && discConnectBtn.isHovered)

                KeycapShadow {
                    target: discCard
                    offset: 2
                    radius: Theme.rCard
                    z: -1
                }

                Rectangle {
                    id: discCard
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Theme.rCard
                    color: discCardWrapper.isHovered ? Theme.container : Theme.base
                    border.color: Theme.line
                    border.width: 1.5
                    antialiasing: true

                    transform: Translate {
                        x: discRowMouse.pressed ? 2 : (discCardWrapper.isHovered ? -1 : 0)
                        y: discRowMouse.pressed ? 2 : (discCardWrapper.isHovered ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spMd
                        anchors.rightMargin: Theme.spMd
                        spacing: Theme.spSm

                        Rectangle {
                            width: 30; height: 30
                            radius: Theme.rChip
                            color: Theme.container
                            border.color: Theme.line
                            border.width: 1.5
                            antialiasing: true

                            Text {
                                anchors.centerIn: parent
                                text: panel.getWifiIcon(dNet.signal, dNet.security)
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.bold: true
                                color: Theme.ink
                            }
                        }

                        ColumnLayout {
                            spacing: 1
                            Layout.fillWidth: true

                            Text {
                                text: dNet.ssid
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: Theme.ink
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: ((dNet.security !== "" && dNet.security !== "--") ? dNet.security : "Open") + " • " + dNet.signal + "% • " + panel.band(dNet.freq)
                                font.family: Theme.font
                                font.pixelSize: Theme.fsCaption
                                color: Theme.ink
                                opacity: 0.6
                            }
                        }

                        // Connect
                        KeycapButton {
                            id: discConnectBtn
                            width: 68; height: 26
                            radius: Theme.rChip
                            shadowOffset: 1.5
                            text: "Connect"
                            textSize: Theme.fsCaption
                            color: Theme.peach
                            onClicked: panel.triggerConnectFlow(dNet.ssid, dNet.security, false)
                        }
                    }

                    MouseArea {
                        id: discRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        onClicked: panel.triggerConnectFlow(dNet.ssid, dNet.security, false)
                    }
                }
            }
        }

        EmptyHint {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 30
            visible: panel.wifiEnabled && panel.savedWifiList.length === 0 && panel.discoveredWifiList.length === 0
            busy: panel.isScanning
            accent: panel.isScanning ? Theme.lavender : Theme.container
            icon: "󰤫"
            title: panel.isScanning ? "Looking for networks" : "No networks found"
            body: panel.isScanning ? "This usually takes a few seconds." : "Move closer to a router or scan again."
            actionText: panel.isScanning ? "" : "Scan again"
            actionIcon: "󰑓"
            onAction: panel.rescan()
        }

        // Spacer
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 18
        }
    }
}
