import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: banner
    Layout.fillWidth: true
    Layout.preferredHeight: shown ? 36 : 0
    visible: Layout.preferredHeight > 0.5
    clip: false

    // Config
    required property var panel
    readonly property bool shown: panel.errorText !== ""

    Behavior on Layout.preferredHeight { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

    // Shadow
    KeycapShadow {
        target: face
        offset: 2
        radius: Theme.rCard
        opacity: face.opacity
    }

    // Face
    Rectangle {
        id: face
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.rose
        border.color: Theme.line
        border.width: 1.5
        opacity: banner.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spMd
            anchors.rightMargin: Theme.spSm
            spacing: Theme.spSm

            Text {
                text: "󰀦"
                font.family: Theme.font
                font.pixelSize: 14
                color: Theme.textOn(face.color)
            }

            Text {
                Layout.fillWidth: true
                text: banner.panel.errorText
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsSmall
                color: Theme.textOn(face.color)
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                text: "󰅖"
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.textOn(face.color)
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: banner.panel.errorText = ""
                }
            }
        }
    }
}
