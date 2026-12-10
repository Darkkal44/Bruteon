import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: sheet
    anchors.fill: parent
    z: 50

    // Config
    required property var panel
    required property Item column
    property var cards: []
    property bool shown: false
    property int cY: 0
    property int cM: 0
    property int cD: 1
    readonly property bool hasNote: panel.hasEvent(cY, cM, cD, panel.eventTick) && panel.getEventText(cY, cM, cD, panel.eventTick) !== "Marked"

    visible: opacity > 0.01
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }

    function openDialog(y, m, d) {
        cY = y; cM = m; cD = d;
        var t = panel.getEventText(y, m, d, panel.eventTick);
        noteInput.text = (t && t !== "Marked") ? t : "";
        shown = true;
        Qt.callLater(function() { noteInput.forceActiveFocus(); noteInput.cursorPosition = noteInput.text.length; });
    }

    function close() {
        shown = false;
        noteInput.focus = false;
    }

    function save() {
        var t = noteInput.text.trim();
        if (t === "") panel.clearEvent(cY, cM, cD);
        else panel.setNote(cY, cM, cD, t);
        close();
    }

    // Scrim
    MouseArea { anchors.fill: parent; onClicked: sheet.close() }

    Repeater {
        model: sheet.cards

        Rectangle {
            required property Item modelData
            readonly property real fit: sheet.column.scale
            x: sheet.column.x + sheet.column.width - (sheet.column.width - modelData.x) * fit
            y: sheet.column.y + modelData.y * fit
            width: modelData.width * fit
            height: modelData.height * fit
            radius: Theme.rCard * fit
            color: Theme.withAlpha(Theme.shadow, 0.45)
        }
    }

    // Card
    Item {
        id: card
        width: parent.width - 24
        height: col.implicitHeight + 32
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.min(parent.height - height - 12, 150) + (sheet.shown ? 0 : 16)
        Behavior on y { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
        scale: sheet.shown ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }

        KeycapShadow { offset: 4; radius: Theme.rCard }

        Rectangle {
            anchors.fill: parent
            radius: Theme.rCard
            color: Theme.base
            border.color: Theme.lineOuter
            border.width: 2

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: col
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spLg
                spacing: Theme.spMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spSm

                    Rectangle {
                        id: badge
                        width: 26; height: 26
                        radius: Theme.rChip
                        color: Theme.lavender
                        border.color: Theme.line
                        border.width: 1.5
                        Text {
                            anchors.centerIn: parent
                            text: "󰠮"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(badge.color)
                        }
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true
                        Text {
                            text: sheet.hasNote ? "Edit note" : "Add note"
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsTitle
                            color: Theme.ink
                        }
                        Text {
                            text: Qt.formatDate(new Date(sheet.cY, sheet.cM, sheet.cD), "dddd, MMMM d")
                            font.family: Theme.fontMedium; font.weight: Font.Medium
                            font.pixelSize: Theme.fsCaption
                            color: Theme.ink
                            opacity: Theme.muted
                        }
                    }
                }

                // Input
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 84
                    radius: Theme.rChip
                    color: Theme.container
                    border.color: noteInput.activeFocus ? Theme.peach : Theme.line
                    border.width: noteInput.activeFocus ? 2 : 1.5

                    ScrollView {
                        anchors.fill: parent
                        anchors.margins: 6

                        TextArea {
                            id: noteInput
                            wrapMode: TextEdit.Wrap
                            color: Theme.ink
                            font.family: Theme.fontMedium; font.weight: Font.Medium
                            font.pixelSize: Theme.fsBody
                            placeholderText: "What's happening this day?"
                            placeholderTextColor: Theme.withAlpha(Theme.ink, Theme.faint)
                            selectByMouse: true
                            background: null
                            Keys.onPressed: (event) => {
                                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                                    sheet.save();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Escape) {
                                    sheet.close();
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spSm

                    KeycapButton {
                        visible: sheet.hasNote
                        width: 34; height: 30
                        radius: Theme.rChip
                        icon: "󰆴"
                        iconSize: 13
                        hoverColor: Theme.rose
                        onClicked: { sheet.panel.clearEvent(sheet.cY, sheet.cM, sheet.cD); sheet.close(); }
                    }

                    Item { Layout.fillWidth: true }

                    KeycapButton {
                        width: 74; height: 30
                        radius: Theme.rChip
                        text: "Cancel"
                        textSize: Theme.fsSmall
                        hoverColor: Theme.container
                        onClicked: sheet.close()
                    }

                    KeycapButton {
                        width: 74; height: 30
                        radius: Theme.rChip
                        text: "Save"
                        textSize: Theme.fsSmall
                        color: Theme.peach
                        onClicked: sheet.save()
                    }
                }
            }
        }
    }
}
