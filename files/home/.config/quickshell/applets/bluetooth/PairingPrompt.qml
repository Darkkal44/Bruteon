import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../components"
import "../../services"
import "../wifi"

// Root
PanelWindow {
    id: win

    // Config
    required property var panel
    readonly property var req: panel.prompt
    property var shownReq: ({})
    readonly property string kind: shownReq.kind || ""
    readonly property bool needsInput: kind === "pin" || kind === "passkey"

    onReqChanged: {
        if (!req) return;
        shownReq = req;
        if (kind !== "display") codeField.text = "";
        if (needsInput) codeField.input.forceActiveFocus();
        else keys.forceActiveFocus();
    }

    visible: req !== null
    color: "transparent"
    focusable: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    function accept() {
        if (needsInput && codeField.text.trim() === "") return;
        panel.answerPrompt(true, codeField.text.trim());
    }

    function reject() {
        panel.answerPrompt(false, "");
    }

    function headline() {
        if (kind === "confirm") return shownReq.incoming ? "Pairing request" : "Confirm code";
        if (kind === "authorize") return "Pairing request";
        if (kind === "service") return "Allow connection?";
        if (kind === "display") return "Type this code";
        return "Enter code";
    }

    function explain() {
        if (kind === "confirm") return "Check that this code matches the one on " + shownReq.name + ".";
        if (kind === "authorize") return shownReq.name + " wants to pair with this computer.";
        if (kind === "service") return shownReq.name + " wants to use a service on this computer.";
        if (kind === "display") return "Type it on " + shownReq.name + ", then press Enter there.";
        if (kind === "pin") return "Enter the PIN for " + shownReq.name + " (often 0000 or 1234).";
        return "Enter the passkey shown on " + shownReq.name + ".";
    }

    // Dim
    Rectangle {
        anchors.fill: parent
        color: Theme.withAlpha("#000000", 0.45)
        MouseArea { anchors.fill: parent }
    }

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: win.reject()
        Keys.onReturnPressed: if (!win.shownReq.incoming && win.kind === "confirm") win.accept()
    }

    // Card
    Item {
        id: card
        anchors.centerIn: parent
        width: 360
        height: col.implicitHeight + Theme.spXl * 2
        scale: win.req ? 1 : 0.92
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }

        KeycapShadow {
            offset: 6
            radius: Theme.rPanel
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.rPanel
            color: Theme.panel
            border.color: Theme.lineOuter
            border.width: 2

            ColumnLayout {
                id: col
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spXl
                spacing: Theme.spMd

                // Badge
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 52
                    Layout.preferredHeight: 52

                    KeycapShadow {
                        offset: 3
                        radius: Theme.rPanel
                    }

                    Rectangle {
                        id: badge
                        anchors.fill: parent
                        radius: Theme.rPanel
                        color: Theme.lavender
                        border.color: Theme.lineOuter
                        border.width: 2

                        Text {
                            anchors.centerIn: parent
                            text: "󰂯"
                            font.family: Theme.font
                            font.pixelSize: 24
                            color: Theme.textOn(badge.color)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: win.headline()
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsHeading
                    color: Theme.ink
                }

                Text {
                    Layout.fillWidth: true
                    text: win.explain()
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: Theme.font
                    font.pixelSize: Theme.fsBody
                    color: Theme.ink
                    opacity: Theme.muted
                }

                // Code
                Row {
                    id: digits
                    Layout.alignment: Qt.AlignHCenter
                    visible: win.kind === "confirm" || win.kind === "display"
                    spacing: Theme.spSm

                    Repeater {
                        model: digits.visible ? (win.shownReq.code || "").split("") : []

                        Rectangle {
                            id: digit
                            required property string modelData
                            required property int index
                            width: 36
                            height: 46
                            radius: Theme.rChip
                            color: win.kind === "display" && index < (win.shownReq.entered || 0) ? Theme.mint : Theme.base
                            border.color: Theme.line
                            border.width: 1.5

                            Text {
                                anchors.centerIn: parent
                                text: digit.modelData
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: 22
                                color: Theme.textOn(digit.color)
                            }
                        }
                    }
                }

                Field {
                    id: codeField
                    visible: win.needsInput
                    placeholder: win.kind === "pin" ? "PIN" : "6-digit passkey"
                    onAccepted: win.accept()
                    input.Keys.onEscapePressed: win.reject()
                }

                // Buttons
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spSm
                    spacing: Theme.spMd

                    KeycapButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: Theme.rCard
                        text: win.shownReq.incoming && !win.needsInput && win.kind !== "display" ? "Deny" : "Cancel"
                        color: Theme.container
                        onClicked: win.reject()
                    }

                    KeycapButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: Theme.rCard
                        visible: win.kind !== "display"
                        text: win.kind === "confirm" || win.needsInput ? "Pair" : "Allow"
                        color: Theme.mint
                        onClicked: win.accept()
                    }
                }
            }
        }
    }
}
