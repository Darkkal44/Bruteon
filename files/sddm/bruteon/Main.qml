import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects

Rectangle {
    id: root
    width: Screen.width
    height: Screen.height
    color: look.lightText

    // Palette
    QtObject {
        id: look
        readonly property string font: "JetBrainsMono Nerd Font"
        readonly property color base: config.base || "#232527"
        readonly property color container: config.container || "#121314"
        readonly property color ink: config.ink || "#e0e2e8"
        readonly property color line: config.line || "#494d52"
        readonly property color shadow: config.shadow || "#050403"
        readonly property color peach: config.peach || "#a2c1e6"
        readonly property color rose: config.rose || "#ffb4ab"
        readonly property color mint: config.mint || "#e9a0b1"
        readonly property color lavender: config.lavender || "#7aa6dc"
        readonly property color darkText: config.darkText || "#101418"
        readonly property color lightText: config.lightText || "#e0e2e8"

        function textOn(c) {
            var x = Qt.color(c);
            return 0.2126 * x.r + 0.7152 * x.g + 0.0722 * x.b > 0.42 ? darkText : lightText;
        }
    }

    // Models
    readonly property int userCount: typeof userModel !== "undefined" ? userModel.rowCount() : 0
    readonly property int sessionCount: typeof sessionModel !== "undefined" ? sessionModel.rowCount() : 0
    property int userIndex: typeof userModel !== "undefined" && userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    readonly property string userLogin: users.currentItem ? users.currentItem.login : (typeof userModel !== "undefined" ? userModel.lastUser : "")
    readonly property string userName: users.currentItem && users.currentItem.full !== "" ? users.currentItem.full : userLogin
    readonly property string sessionName: sessions.currentItem ? sessions.currentItem.title : "Session"

    ListView {
        id: users
        width: 1; height: 1; opacity: 0
        model: typeof userModel !== "undefined" ? userModel : null
        currentIndex: root.userIndex
        delegate: Item {
            property string login: model.name || ""
            property string full: model.realName || ""
        }
    }

    ListView {
        id: sessions
        width: 1; height: 1; opacity: 0
        model: typeof sessionModel !== "undefined" ? sessionModel : null
        currentIndex: root.sessionIndex
        delegate: Item { property string title: model.name || "" }
    }

    // State
    property bool shown: false
    property bool verifying: false
    property bool accepted: false
    property bool failed: false
    property bool reveal: false
    property string armed: ""
    property date now: new Date()

    readonly property bool clock24: String(config.clock24) !== "false"
    readonly property bool capsOn: typeof keyboard !== "undefined" && keyboard.capsLock === true
    readonly property string hh: {
        var h = now.getHours();
        if (!clock24) h = h % 12 || 12;
        return (h < 10 ? "0" : "") + h;
    }
    readonly property string greeting: {
        var h = now.getHours();
        if (h < 5 || h >= 21) return "Good night";
        if (h < 12) return "Good morning";
        if (h < 17) return "Good afternoon";
        return "Good evening";
    }
    readonly property string message: armed !== "" ? "Click again to " + (armed === "reboot" ? "reboot" : "shut down")
        : failed ? "Wrong password, try again"
        : capsOn ? "Caps Lock is on" : ""

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Timer { interval: 120; running: true; onTriggered: { root.shown = true; input.forceActiveFocus(); } }
    Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }
    Timer { id: forget; interval: 2600; onTriggered: root.failed = false }
    Timer { id: giveUp; interval: 10000; onTriggered: root.verifying = false }

    function grab() { input.forceActiveFocus(); }

    function submit() {
        if (verifying || accepted || input.text === "" || typeof sddm === "undefined") return;
        failed = false;
        verifying = true;
        giveUp.restart();
        sddm.login(userLogin, input.text, sessionIndex);
    }

    function cycleUser(step) {
        if (userCount < 2 || verifying || accepted) return;
        userIndex = (userIndex + step + userCount) % userCount;
        input.text = "";
        failed = false;
    }

    function cycleSession(step) {
        if (sessionCount < 2 || verifying || accepted) return;
        sessionIndex = (sessionIndex + step + sessionCount) % sessionCount;
    }

    function power(action) {
        if (typeof sddm === "undefined") return;
        if (action !== "suspend" && armed !== action) {
            armed = action;
            disarm.restart();
            return;
        }
        armed = "";
        if (action === "suspend") sddm.suspend();
        else if (action === "reboot") sddm.reboot();
        else sddm.powerOff();
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        function onLoginSucceeded() {
            giveUp.stop();
            root.verifying = false;
            root.accepted = true;
            leave.start();
        }
        function onLoginFailed() {
            giveUp.stop();
            root.verifying = false;
            input.text = "";
            root.failed = true;
            forget.restart();
            shakeAnim.restart();
        }
    }

    Timer { id: leave; interval: 260; onTriggered: root.shown = false }

    // Backdrop
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl(config.background || "bg.jpg")
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.width
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.shown ? 0.4 : 0.15
        Behavior on opacity { NumberAnimation { duration: 280 } }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.grab()
    }

    // Stage
    Item {
        id: stage
        readonly property real s: Math.max(0.6, Math.min(root.width / 1366, root.height / 768))
        anchors.centerIn: parent
        width: root.width / s
        height: root.height / s
        scale: s

        Item {
            id: rise
            property real k: root.shown ? 1 : 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - card.height) / 2 - 12
            width: card.width
            height: card.height
            opacity: Math.min(1, k)
            transform: Translate { y: (1 - rise.k) * 34 }
            Behavior on k { NumberAnimation { duration: root.accepted ? 220 : 420; easing.type: root.accepted ? Easing.InCubic : Easing.OutBack } }

            Cap {
                id: card
                width: 420
                height: sheet.height
                radius: 18
                depth: 10
                borderWidth: 3
                color: look.base
                line: look.line
                shadow: look.shadow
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
                        color: look.peach
                        border.color: look.line
                        border.width: 3
                        readonly property color ink: look.textOn(color)

                        Text {
                            x: 24; y: 20
                            text: "󰣇  BRUTEON"
                            font.family: look.font
                            font.bold: true
                            font.pixelSize: 11
                            color: header.ink
                        }

                        Text {
                            x: header.width - width - 24; y: 20
                            width: Math.min(implicitWidth, 200)
                            elide: Text.ElideRight
                            text: typeof sddm !== "undefined" ? sddm.hostName || "" : ""
                            textFormat: Text.PlainText
                            font.family: look.font
                            font.bold: true
                            font.pixelSize: 11
                            color: header.ink
                            opacity: 0.7
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 46
                            spacing: 10

                            Text {
                                id: time
                                text: root.hh + ":" + Qt.formatDateTime(root.now, "mm")
                                font.family: look.font
                                font.weight: Font.ExtraBold
                                font.pixelSize: 92
                                font.letterSpacing: -4
                                color: header.ink
                            }

                            Text {
                                visible: !root.clock24
                                anchors.baseline: time.baseline
                                text: root.now.getHours() >= 12 ? "PM" : "AM"
                                font.family: look.font
                                font.bold: true
                                font.pixelSize: 20
                                color: header.ink
                                opacity: 0.7
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 170
                            text: Qt.formatDateTime(root.now, "dddd, d MMMM")
                            font.family: look.font
                            font.bold: true
                            font.pixelSize: 13
                            color: header.ink
                        }
                    }

                    // Body
                    Item {
                        width: parent.width
                        height: 210

                        Rectangle {
                            id: face
                            x: 24; y: 22
                            width: 46; height: 46
                            radius: 10
                            color: look.container
                            border.color: look.line
                            border.width: 2

                            Text {
                                anchors.centerIn: parent
                                visible: avatar.status !== Image.Ready
                                text: "󰀄"
                                font.family: look.font
                                font.pixelSize: 22
                                color: look.textOn(face.color)
                            }

                            Image {
                                id: avatar
                                anchors.fill: parent
                                anchors.margins: 2
                                source: config.avatar ? Qt.resolvedUrl(config.avatar) : ""
                                sourceSize: Qt.size(96, 96)
                                fillMode: Image.PreserveAspectCrop
                                layer.enabled: true
                                layer.effect: OpacityMask {
                                    maskSource: Rectangle { width: avatar.width; height: avatar.height; radius: 8 }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: root.userCount > 1
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: { root.cycleUser(1); root.grab(); }
                            }
                        }

                        Column {
                            x: 84
                            anchors.verticalCenter: face.verticalCenter
                            spacing: 2

                            Text {
                                width: 150
                                elide: Text.ElideRight
                                text: root.userName
                                textFormat: Text.PlainText
                                font.family: look.font
                                font.bold: true
                                font.pixelSize: 16
                                color: look.ink
                            }

                            Text {
                                text: root.userCount > 1 ? "Click avatar to switch" : root.greeting
                                font.family: look.font
                                font.pixelSize: 10
                                color: look.ink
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

                                delegate: Key {
                                    required property var modelData
                                    readonly property bool hot: root.armed === modelData.key
                                    theme: look
                                    color: hot ? look.rose : look.base
                                    icon: modelData.icon
                                    held: hot
                                    onClicked: { root.power(modelData.key); root.grab(); }
                                }
                            }
                        }

                        // Password
                        Rectangle {
                            id: field
                            x: 24; y: 84
                            width: parent.width - 48; height: 50
                            radius: 10
                            color: root.accepted ? look.mint : root.failed ? look.rose : look.container
                            border.color: input.activeFocus && input.text !== "" ? look.peach : look.line
                            border.width: 2
                            readonly property color ink: look.textOn(color)

                            Behavior on color { ColorAnimation { duration: 140 } }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.IBeamCursor
                                onClicked: root.grab()
                            }

                            Text {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.accepted ? "󰿆" : "󰌾"
                                font.family: look.font
                                font.pixelSize: 16
                                color: field.ink
                            }

                            Text {
                                x: 44
                                anchors.verticalCenter: parent.verticalCenter
                                visible: input.text === "" || root.accepted
                                text: root.accepted ? "Welcome back" : root.failed ? "Wrong password" : "Password"
                                font.family: look.font
                                font.bold: true
                                font.pixelSize: 11
                                color: field.ink
                                opacity: root.failed || root.accepted ? 1 : 0.6
                            }

                            Item {
                                id: well
                                x: 44
                                width: parent.width - 126
                                height: parent.height
                                clip: true
                                visible: input.text !== "" && !root.accepted
                                opacity: root.verifying ? 0.45 : 1

                                Row {
                                    visible: !root.reveal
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
                                    visible: root.reveal
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.min(0, well.width - width)
                                    text: root.reveal ? input.text : ""
                                    textFormat: Text.PlainText
                                    font.family: look.font
                                    font.bold: true
                                    font.pixelSize: 13
                                    color: field.ink
                                }
                            }

                            Text {
                                x: parent.width - 72
                                anchors.verticalCenter: parent.verticalCenter
                                visible: input.text !== "" && !root.accepted
                                text: root.reveal ? "󰈉" : "󰈈"
                                font.family: look.font
                                font.pixelSize: 16
                                color: field.ink
                                opacity: eye.containsMouse ? 1 : 0.6

                                MouseArea {
                                    id: eye
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.reveal = !root.reveal; root.grab(); }
                                }
                            }

                            Key {
                                x: parent.width - 43; y: 7
                                radius: 6
                                depth: 2
                                theme: look
                                color: look.peach
                                icon: root.verifying ? "󰔟" : "󰁔"
                                onClicked: { root.submit(); root.grab(); }
                            }
                        }

                        // Session
                        Row {
                            x: 24; y: 152
                            spacing: 10

                            Key {
                                theme: look
                                icon: "󰅁"
                                onClicked: { root.cycleSession(-1); root.grab(); }
                            }

                            Key {
                                width: field.width - 92
                                theme: look
                                color: look.container
                                icon: "󰍹"
                                iconSize: 14
                                label: root.sessionName
                                onClicked: { root.cycleSession(1); root.grab(); }
                            }

                            Key {
                                theme: look
                                icon: "󰅂"
                                onClicked: { root.cycleSession(1); root.grab(); }
                            }
                        }
                    }
                }

                // Edge
                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    color: "transparent"
                    border.color: look.line
                    border.width: 3
                }
            }

            // Notice
            Cap {
                x: (card.width - width) / 2
                y: card.height + 26
                visible: root.message !== ""
                width: noticeText.implicitWidth + 28
                height: 30
                radius: 6
                depth: 3
                borderWidth: 2
                color: look.rose
                line: look.line
                shadow: look.shadow

                Text {
                    id: noticeText
                    anchors.centerIn: parent
                    text: root.message
                    font.family: look.font
                    font.bold: true
                    font.pixelSize: 10
                    color: look.textOn(look.rose)
                }
            }
        }
    }

    // Input
    ListModel { id: dots }

    TextInput {
        id: input
        width: 1; height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: root.verifying || root.accepted
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        onTextChanged: {
            while (dots.count < text.length) dots.append({});
            while (dots.count > text.length) dots.remove(dots.count - 1);
            if (text !== "") root.failed = false;
        }
        onAccepted: root.submit()
        Keys.onEscapePressed: text = ""
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_F1) { root.cycleSession(1); event.accepted = true; }
            else if (event.key === Qt.Key_F2) { root.cycleUser(1); event.accepted = true; }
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
}
