import QtQuick
import QtQuick.Layouts
import qs.services

// Root
Item {
    id: hdr

    // Config
    property string icon: ""
    property color accent: Theme.peach
    property string title: ""
    property string subtitle: ""
    property bool showClose: true
    default property alias actions: actionRow.data
    signal closeRequested()

    height: 56

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spLg
        anchors.rightMargin: Theme.spLg
        spacing: Theme.spMd

        // Badge
        Item {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            visible: hdr.icon !== ""

            KeycapShadow {
                target: badge
                offset: 2
                radius: Theme.rChip
            }

            Rectangle {
                id: badge
                anchors.fill: parent
                radius: Theme.rChip
                color: hdr.accent
                border.color: Theme.line
                border.width: 1.5
                Behavior on color { ColorAnimation { duration: Theme.durMed } }

                Text {
                    anchors.centerIn: parent
                    text: hdr.icon
                    font.family: Theme.font
                    font.pixelSize: 15
                    color: Theme.textOn(badge.color)
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: hdr.title
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsTitle
                color: Theme.ink
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: hdr.subtitle !== ""
                text: hdr.subtitle
                font.family: Theme.fontMedium; font.weight: Font.Medium
                font.pixelSize: Theme.fsCaption
                color: Theme.ink
                opacity: Theme.muted
                elide: Text.ElideRight
            }
        }

        Row {
            id: actionRow
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.spSm
        }

        KeycapButton {
            visible: hdr.showClose
            width: 28; height: 28
            radius: Theme.rChip
            shadowOffset: 1.5
            icon: "󰅖"
            iconSize: 13
            hoverColor: Theme.rose
            onClicked: hdr.closeRequested()
        }
    }

    // Divider
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - Theme.spLg * 2
        height: 1.5
        color: Theme.line
        opacity: Theme.isDark ? 0.9 : 0.2
    }
}
