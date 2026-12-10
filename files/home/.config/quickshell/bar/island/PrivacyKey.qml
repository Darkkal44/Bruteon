import QtQuick
import "../../components"
import "../../services"

// Privacy key
Item {
    id: key

    property bool active: false
    property bool compact: false
    property bool muted: false
    property string icon: ""
    property string label: ""
    property color tint: Theme.peach
    property bool announce: false
    property bool sticky: false
    property real progress: -1
    readonly property bool metered: progress >= 0
    readonly property bool wide: !compact && (announce || mouse.containsMouse)

    signal clicked()

    width: active ? (wide ? content.implicitWidth + 16 : (metered ? 44 : 28)) : 0
    height: 28
    visible: width > 0
    scale: active ? 1.0 : 0.8
    opacity: active ? 1.0 : 0.0
    anchors.verticalCenter: parent.verticalCenter

    onActiveChanged: {
        if (sticky) return;
        announce = active;
        if (active) quiet.restart();
    }

    Behavior on width { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

    Timer {
        id: quiet
        interval: 3000
        onTriggered: key.announce = false
    }

    KeycapShadow {
        offset: 2
        radius: Theme.rChip
    }

    Rectangle {
        id: face
        anchors.fill: parent
        radius: Theme.rChip
        color: key.muted ? Theme.container : key.tint
        border.color: Theme.line
        border.width: 1.5
        clip: true

        transform: Translate {
            x: mouse.pressed ? 2 : (mouse.containsMouse ? -1 : 0)
            y: mouse.pressed ? 2 : (mouse.containsMouse ? -1 : 0)
        }

        // Progress
        Rectangle {
            id: meter
            x: 7
            y: parent.height - 8
            width: parent.width - 14
            height: 4
            radius: 2
            visible: key.metered
            color: Theme.withAlpha(Theme.textOn(face.color), 0.16)
            readonly property color tone: Theme.textOn(face.color)

            Rectangle {
                height: parent.height
                radius: parent.radius
                visible: key.progress > 0
                width: Math.max(height, parent.width * key.progress)
                color: meter.tone
                Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
            }

            // Sweep
            Rectangle {
                id: sweep
                width: Math.max(8, meter.width * 0.3)
                height: parent.height
                radius: parent.radius
                visible: key.metered && key.progress === 0
                color: meter.tone

                SequentialAnimation on x {
                    running: sweep.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 0; to: meter.width - sweep.width; duration: 800; easing.type: Easing.InOutSine }
                    NumberAnimation { from: meter.width - sweep.width; to: 0; duration: 800; easing.type: Easing.InOutSine }
                }
            }
        }

        Row {
            id: content
            x: key.wide ? 8 : (face.width - glyph.width) / 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: key.metered ? -3 : 0
            spacing: 6

            Text {
                id: glyph
                text: key.icon
                font.family: Theme.font
                font.pixelSize: 14
                color: Theme.textOn(face.color)
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: key.label
                textFormat: Text.PlainText
                width: Math.min(implicitWidth, 150)
                elide: Text.ElideRight
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsBody
                color: Theme.textOn(face.color)
                visible: key.wide
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: key.clicked()
    }
}
