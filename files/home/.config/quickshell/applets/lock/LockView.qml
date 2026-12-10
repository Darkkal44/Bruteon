import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import qs.services

// Lock view
Item {
    id: view

    required property var ctl

    readonly property bool shown: ctl.surfaceReady && !ctl.unlocking
    readonly property real s: Math.max(0.6, Math.min(width / 1366, height / 768))
    readonly property string home: Quickshell.env("HOME")

    function grab() {
        input.forceActiveFocus();
    }

    // Backdrop
    Rectangle {
        anchors.fill: parent
        color: "#0b0d10"
    }

    Image {
        id: wall
        anchors.fill: parent
        source: "file://" + view.home + "/.cache/current_wallpaper?v=" + view.ctl.wallTimestamp
        sourceSize.width: view.width
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: status === Image.Ready && !view.ctl.unlocking ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durSlow } }
    }

    Image {
        anchors.fill: parent
        source: wall.status === Image.Error ? "file://" + view.home + "/.cache/current_wallpaper_blur.png?v=" + view.ctl.wallTimestamp : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: view.shown ? 0.4 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durSlow } }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: (wheel) => { wheel.accepted = true; }
        onClicked: view.grab()
    }

    // Stage
    Item {
        anchors.centerIn: parent
        width: view.width / view.s
        height: view.height / view.s
        scale: view.s

        Rise {
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - card.height) / 2 - 12
            shown: view.shown
            from: 34

            Cap {
                id: card
                width: 420
                height: sheet.height
                radius: 18
                depth: 10
                borderWidth: 3
                transform: Translate { id: shake }

                Column {
                    id: sheet
                    width: parent.width

                    // Header
                    Rectangle {
                        id: header
                        width: parent.width
                        height: 212
                        topLeftRadius: 18
                        topRightRadius: 18
                        color: Theme.peach
                        border.color: Theme.line
                        border.width: 3

                        readonly property color ink: Theme.textOn(color)

                        Row {
                            x: 24; y: 20
                            spacing: Theme.spSm
                            visible: view.ctl.weatherText !== ""

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: view.ctl.weatherIcon
                                font.family: Theme.font
                                font.pixelSize: 16
                                color: header.ink
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, 220)
                                text: view.ctl.weatherText
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: header.ink
                            }
                        }

                        Row {
                            x: header.width - width - 24; y: 20
                            spacing: Theme.spMd

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: view.ctl.wifiName !== "" ? "󰖩" : "󰖪"
                                font.family: Theme.font
                                font.pixelSize: 16
                                color: header.ink
                            }

                            Row {
                                visible: view.ctl.battery >= 0
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spXs

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: view.ctl.batteryIcon
                                    font.family: Theme.font
                                    font.pixelSize: 15
                                    color: header.ink
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: view.ctl.battery + "%"
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsBody
                                    color: header.ink
                                }
                            }
                        }

                        // Time
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 46
                            spacing: 10

                            Text {
                                id: time
                                text: view.ctl.hh + ":" + view.ctl.mm
                                font.family: Theme.font
                                font.weight: Font.ExtraBold
                                font.pixelSize: 92
                                font.letterSpacing: -4
                                color: header.ink
                            }

                            Text {
                                visible: !Settings.clock24
                                anchors.baseline: time.baseline
                                text: view.ctl.ampm
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: 20
                                color: header.ink
                                opacity: 0.7
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 170
                            text: view.ctl.dayName + ", " + view.ctl.dateText
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsTitle
                            color: header.ink
                        }
                    }

                    // Body
                    Item {
                        width: parent.width
                        height: 154

                        Rectangle {
                            id: face
                            x: 24; y: 22
                            width: 46; height: 46
                            radius: Theme.rCard
                            color: avatar.status === Image.Ready ? Theme.lineOuter : Theme.container
                            border.color: Theme.lineOuter
                            border.width: 2

                            Text {
                                anchors.centerIn: parent
                                visible: avatar.status !== Image.Ready
                                text: "󰀄"
                                font.family: Theme.font
                                font.pixelSize: 22
                                color: Theme.textOn(face.color)
                            }

                            Image {
                                id: avatar
                                anchors.fill: parent
                                anchors.margins: 2
                                source: "file://" + view.home + "/.config/quickshell/assets/avatar.png"
                                sourceSize: Qt.size(96, 96)
                                fillMode: Image.PreserveAspectCrop
                                cache: false
                                layer.enabled: !Theme.software
                                layer.effect: OpacityMask {
                                    maskSource: Rectangle { width: avatar.width; height: avatar.height; radius: Theme.rCard - 2 }
                                }
                            }
                        }

                        Column {
                            x: 84
                            anchors.verticalCenter: face.verticalCenter
                            spacing: 2

                            Text {
                                width: 150
                                text: view.ctl.userName
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsHeading
                                color: card.ink
                            }

                            Text {
                                text: view.ctl.greeting
                                font.family: Theme.font
                                font.pixelSize: Theme.fsSmall
                                color: card.ink
                                opacity: 0.65
                            }
                        }

                        // Power
                        Row {
                            x: parent.width - width - 24
                            anchors.verticalCenter: face.verticalCenter
                            spacing: 10

                            Repeater {
                                model: [
                                    { key: "suspend", icon: "󰒲" },
                                    { key: "reboot", icon: "󰜉" },
                                    { key: "poweroff", icon: "󰐥" }
                                ]

                                delegate: Button {
                                    required property var modelData
                                    readonly property bool hot: view.ctl.armed === modelData.key
                                    width: 36; height: 36
                                    depth: 3
                                    color: hot ? Theme.rose : Theme.base
                                    icon: modelData.icon
                                    iconSize: 16
                                    held: hot
                                    onClicked: {
                                        view.ctl.power(modelData.key);
                                        view.grab();
                                    }
                                }
                            }
                        }

                        // Password
                        Rectangle {
                            id: field
                            x: 24; y: 84
                            width: parent.width - 48; height: 50
                            radius: Theme.rCard
                            color: view.ctl.accepted ? Theme.mint : view.ctl.authFailed ? Theme.rose : Theme.container
                            border.color: Theme.lineOuter
                            border.width: 2

                            readonly property color ink: Theme.textOn(color)

                            Behavior on color { ColorAnimation { duration: Theme.durFast } }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.IBeamCursor
                                onClicked: view.grab()
                            }

                            Text {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: view.ctl.accepted ? "󰿆" : "󰌾"
                                font.family: Theme.font
                                font.pixelSize: 16
                                color: field.ink
                            }

                            Text {
                                x: 44
                                anchors.verticalCenter: parent.verticalCenter
                                visible: view.ctl.buffer === ""
                                text: view.ctl.accepted ? "Welcome back" : view.ctl.verifying ? "Checking…" : view.ctl.authFailed ? view.ctl.failText : "Password"
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: field.ink
                                opacity: view.ctl.authFailed || view.ctl.accepted ? 1 : 0.6
                            }

                            Item {
                                id: well
                                x: 44
                                width: parent.width - 126
                                height: parent.height
                                clip: true
                                visible: view.ctl.buffer !== ""
                                opacity: view.ctl.verifying ? 0.45 : 1

                                Row {
                                    visible: !view.ctl.showPassword
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.min(0, well.width - width)
                                    spacing: 6

                                    Repeater {
                                        model: dots
                                        delegate: Rectangle {
                                            width: 10; height: 10
                                            radius: 3
                                            color: field.ink
                                            NumberAnimation on scale { from: 0.2; to: 1; duration: 160; easing.type: Easing.OutBack }
                                        }
                                    }
                                }

                                Text {
                                    visible: view.ctl.showPassword
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.min(0, well.width - width)
                                    text: view.ctl.buffer
                                    textFormat: Text.PlainText
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsTitle
                                    color: field.ink
                                }
                            }

                            Text {
                                x: parent.width - 72
                                anchors.verticalCenter: parent.verticalCenter
                                visible: view.ctl.buffer !== ""
                                text: view.ctl.showPassword ? "󰈉" : "󰈈"
                                font.family: Theme.font
                                font.pixelSize: 16
                                color: field.ink
                                opacity: eye.containsMouse ? 1 : 0.6

                                MouseArea {
                                    id: eye
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        view.ctl.showPassword = !view.ctl.showPassword;
                                        view.grab();
                                    }
                                }
                            }

                            Button {
                                x: parent.width - 43; y: 7
                                width: 36; height: 36
                                radius: Theme.rChip
                                depth: 2
                                color: Theme.peach
                                icon: view.ctl.verifying ? "󰔟" : "󰁔"
                                iconSize: 16
                                onClicked: {
                                    view.ctl.submit();
                                    view.grab();
                                }
                            }
                        }
                    }

                    // Media
                    Item {
                        width: parent.width
                        height: 78
                        visible: MediaService.hasPlayer

                        Rectangle {
                            width: parent.width; height: 3
                            color: Theme.line
                        }

                        Rectangle {
                            id: cover
                            x: 24; y: 17
                            width: 46; height: 46
                            radius: Theme.rCard
                            color: art.status === Image.Ready ? Theme.lineOuter : Theme.lavender
                            border.color: Theme.lineOuter
                            border.width: 2

                            Text {
                                anchors.centerIn: parent
                                visible: art.status !== Image.Ready
                                text: "󰎈"
                                font.family: Theme.font
                                font.pixelSize: 20
                                color: Theme.textOn(cover.color)
                            }

                            Image {
                                id: art
                                anchors.fill: parent
                                anchors.margins: 2
                                source: MediaService.artUrl
                                sourceSize: Qt.size(96, 96)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                layer.enabled: !Theme.software
                                layer.effect: OpacityMask {
                                    maskSource: Rectangle { width: art.width; height: art.height; radius: Theme.rCard - 2 }
                                }
                            }
                        }

                        Column {
                            x: 84
                            anchors.verticalCenter: cover.verticalCenter
                            width: 170
                            spacing: 3

                            Text {
                                width: parent.width
                                text: MediaService.trackTitle
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: card.ink
                            }

                            Text {
                                width: parent.width
                                text: MediaService.trackArtist
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: Theme.fsSmall
                                color: card.ink
                                opacity: 0.65
                            }
                        }

                        Row {
                            x: parent.width - width - 24
                            anchors.verticalCenter: cover.verticalCenter
                            spacing: 10

                            Button {
                                width: 36; height: 36
                                depth: 3
                                icon: "󰒮"; iconSize: 15
                                onClicked: { MediaService.previous(); view.grab(); }
                            }

                            Button {
                                width: 36; height: 36
                                depth: 3
                                icon: MediaService.isPlaying ? "󰏤" : "󰐊"; iconSize: 16
                                onClicked: { MediaService.togglePlaying(); view.grab(); }
                            }

                            Button {
                                width: 36; height: 36
                                depth: 3
                                icon: "󰒭"; iconSize: 15
                                onClicked: { MediaService.next(); view.grab(); }
                            }
                        }
                    }
                }

                // Edge
                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    color: "transparent"
                    border.color: Theme.line
                    border.width: 3
                }
            }

            // Notice
            Cap {
                id: notice
                readonly property string message: view.ctl.armed !== "" ? "Click again to " + (view.ctl.armed === "reboot" ? "reboot" : "shut down") : view.ctl.capsOn ? "Caps Lock is on" : ""
                x: (card.width - width) / 2
                y: card.height + 26
                visible: message !== ""
                width: noticeText.implicitWidth + 28
                height: 30
                radius: Theme.rChip
                depth: 3
                borderWidth: 2
                color: Theme.rose

                Text {
                    id: noticeText
                    anchors.centerIn: parent
                    text: notice.message
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsSmall
                    color: notice.ink
                }
            }
        }
    }

    // Dots
    ListModel { id: dots }

    function syncDots() {
        var n = ctl.buffer.length;
        while (dots.count < n) dots.append({});
        while (dots.count > n) dots.remove(dots.count - 1);
    }

    // Input
    TextInput {
        id: input
        width: 1; height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: view.ctl.verifying || view.ctl.accepted
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        onTextEdited: view.ctl.type(text)
        onAccepted: view.ctl.submit()
        Keys.onEscapePressed: view.ctl.type("")
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_CapsLock) view.ctl.checkCaps();
        }
        Keys.onReleased: (event) => {
            if (event.key === Qt.Key_CapsLock) view.ctl.checkCaps();
        }
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shake; property: "x"; to: -16; duration: 45 }
        NumberAnimation { target: shake; property: "x"; to: 14; duration: 55 }
        NumberAnimation { target: shake; property: "x"; to: -9; duration: 55 }
        NumberAnimation { target: shake; property: "x"; to: 6; duration: 55 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 60 }
    }

    Connections {
        target: view.ctl
        function onBufferChanged() {
            if (input.text !== view.ctl.buffer) input.text = view.ctl.buffer;
            view.syncDots();
        }
        function onAuthFailedTriggered() { shakeAnim.restart(); }
    }

    Component.onCompleted: {
        input.text = ctl.buffer;
        syncDots();
        grab();
    }
}
