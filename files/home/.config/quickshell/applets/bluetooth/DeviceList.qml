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

    ColumnLayout {
        width: listScroll.width - 8
        spacing: Theme.spSm

        // Header
        Text {
            Layout.topMargin: 4
            text: "PAIRED DEVICES"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsSmall
            font.letterSpacing: 0.6
            color: Theme.ink
            visible: panel.btPowered && panel.pairedDevices.length > 0
        }

        // Paired
        Repeater {
            model: panel.btPowered ? panel.pairedDevices : []
            delegate: Item {
                id: pairedCardWrapper
                Layout.fillWidth: true
                height: 52

                property var dev: modelData
                readonly property string job: panel.jobs[dev.address] || ""
                property bool isHovered: pairedRowMouse.containsMouse || (pairedForgetBtn && pairedForgetBtn.isHovered) || (pairedConnectBtn && pairedConnectBtn.isHovered)

                KeycapShadow {
                    target: pairedCard
                    offset: 2
                    radius: Theme.rCard
                    z: -1
                }

                Rectangle {
                    id: pairedCard
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Theme.rCard
                    color: dev.connected ? Theme.mint : (pairedCardWrapper.isHovered ? Theme.base : Theme.container)
                    border.color: Theme.line
                    border.width: 1.5
                    antialiasing: true

                    transform: Translate {
                        x: pairedRowMouse.pressed ? 2 : (pairedCardWrapper.isHovered ? -1 : 0)
                        y: pairedRowMouse.pressed ? 2 : (pairedCardWrapper.isHovered ? -1 : 0)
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
                            color: dev.connected ? Theme.base : Theme.container
                            border.color: Theme.line
                            border.width: 1.5
                            antialiasing: true

                            Text {
                                anchors.centerIn: parent
                                text: panel.getBtIcon(dev.name, dev.icon)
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
                                text: dev.name || "Unknown Device"
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: Theme.textOn(pairedCard.color)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            // Status
                            Text {
                                text: pairedCardWrapper.job === "pairing" ? "Pairing…" : pairedCardWrapper.job === "connecting" ? "Connecting…" : pairedCardWrapper.job === "disconnecting" ? "Disconnecting…" : (dev.connected ? (dev.batteryAvailable ? ("Connected • " + Math.round(dev.battery * 100) + "%") : "Connected") : "Not connected")
                                font.family: Theme.font
                                font.pixelSize: Theme.fsCaption
                                color: Theme.textOn(pairedCard.color)
                                opacity: dev.connected ? 1.0 : 0.6
                            }
                        }

                        // Actions
                        RowLayout {
                            spacing: 6

                            KeycapButton {
                                id: pairedForgetBtn
                                width: 52; height: 26
                                radius: Theme.rChip
                                shadowOffset: 1.5
                                text: "Forget"
                                textSize: Theme.fsCaption
                                color: Theme.base
                                hoverColor: Theme.rose
                                onClicked: dev.forget()
                            }

                            KeycapButton {
                                id: pairedConnectBtn
                                width: 76; height: 26
                                radius: Theme.rChip
                                shadowOffset: 1.5
                                text: pairedCardWrapper.job !== "" ? "Wait…" : (dev.connected ? "Disconnect" : "Connect")
                                textSize: Theme.fsCaption
                                color: dev.connected ? Theme.rose : Theme.mint
                                onClicked: {
                                    panel.toggleConnect(dev);
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: pairedRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        onClicked: {
                            panel.toggleConnect(dev);
                        }
                    }
                }
            }
        }

        // Header
        Text {
            Layout.topMargin: 4
            text: "DISCOVERED DEVICES"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsSmall
            font.letterSpacing: 0.6
            color: Theme.ink
            visible: panel.btPowered && panel.scannedDevices.length > 0
        }

        // Discovered
        Repeater {
            model: panel.btPowered ? panel.scannedDevices : []
            delegate: Item {
                id: scannedCardWrapper
                Layout.fillWidth: true
                height: 52

                property var sDev: modelData
                readonly property string job: panel.jobs[sDev.address] || ""
                property bool isHovered: scannedRowMouse.containsMouse || (scanPairBtn && scanPairBtn.isHovered)

                KeycapShadow {
                    target: scannedCard
                    offset: 2
                    radius: Theme.rCard
                    z: -1
                }

                Rectangle {
                    id: scannedCard
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Theme.rCard
                    color: scannedCardWrapper.isHovered ? Theme.container : Theme.base
                    border.color: Theme.line
                    border.width: 1.5
                    antialiasing: true

                    transform: Translate {
                        x: scannedRowMouse.pressed ? 2 : (scannedCardWrapper.isHovered ? -1 : 0)
                        y: scannedRowMouse.pressed ? 2 : (scannedCardWrapper.isHovered ? -1 : 0)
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
                                text: panel.getBtIcon(sDev.name, sDev.icon)
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.ink
                            }
                        }

                        ColumnLayout {
                            spacing: 1
                            Layout.fillWidth: true

                            // Info
                            Text {
                                text: (sDev.name && sDev.name !== sDev.address) ? sDev.name : "Unnamed Device"
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: Theme.ink
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: scannedCardWrapper.job === "connecting" ? "Connecting…" : (scannedCardWrapper.job !== "" ? "Pairing…" : "Ready to pair")
                                font.family: Theme.font
                                font.pixelSize: Theme.fsCaption
                                color: Theme.ink
                                opacity: 0.6
                            }
                        }

                        // Pair
                        KeycapButton {
                            id: scanPairBtn
                            width: 66; height: 26
                            radius: Theme.rChip
                            shadowOffset: 1.5
                            text: scannedCardWrapper.job !== "" ? "Cancel" : "Pair"
                            textSize: Theme.fsCaption
                            color: scannedCardWrapper.job !== "" ? Theme.rose : Theme.peach
                            onClicked: {
                                if (scannedCardWrapper.job !== "") panel.cancelJob(sDev.address);
                                else panel.pair(sDev);
                            }
                        }
                    }

                    MouseArea {
                        id: scannedRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        onClicked: panel.pair(sDev)
                    }
                }
            }
        }

        EmptyHint {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 30
            visible: !panel.btPowered || (panel.scannedDevices.length === 0 && panel.pairedDevices.length === 0)
            busy: panel.btPowered && panel.btDiscovering
            accent: busy ? Theme.lavender : Theme.container
            icon: panel.btPowered ? "󰂯" : "󰂲"
            title: !panel.btPowered ? "Bluetooth is off" : (busy ? "Looking for devices" : "No devices nearby")
            body: !panel.btPowered ? "Turn it on to pair headphones, phones and more." : (busy ? "Put your device in pairing mode." : "Make sure the device is discoverable, then scan.")
            actionText: !panel.btPowered ? "Turn on" : (busy ? "" : "Scan")
            actionIcon: !panel.btPowered ? "󰂯" : "󰑓"
            onAction: {
                if (!panel.btPowered) { if (panel.adapter) panel.adapter.enabled = true; }
                else panel.startScan();
            }
        }

        // Spacer
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 18
        }
    }
}
