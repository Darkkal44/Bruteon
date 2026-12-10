import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root

    // Config
    property string icon: ""
    property string text: ""
    property real iconSize: 11
    property real textSize: Theme.fsBody
    property color color: Theme.base
    property color hoverColor: color
    property color pressedColor: color
    property color textColor: Theme.textOn(face.color)
    property color borderColor: Theme.line
    property real borderWidth: 1.5
    property color shadowColor: Theme.shadow
    property real shadowOffset: 1.5
    property real radius: Theme.rChip
    property real pressOffset: 1.5
    property real hoverOffset: -1
    property bool active: false
    property color activeColor: Theme.peach
    property int spacing: 6
    property bool horizontal: true
    property int acceptedButtons: Qt.LeftButton | Qt.RightButton

    signal clicked(var mouse)

    Layout.preferredWidth: width
    Layout.preferredHeight: height
    Layout.alignment: Qt.AlignVCenter

    readonly property bool isHovered: mouseArea.containsMouse
    readonly property bool isPressed: mouseArea.pressed

    // Shadow
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: root.shadowOffset * Theme.shadowScale
        anchors.leftMargin: root.shadowOffset * Theme.shadowScale
        anchors.bottomMargin: -root.shadowOffset * Theme.shadowScale
        anchors.rightMargin: -root.shadowOffset * Theme.shadowScale
        radius: root.radius
        color: root.shadowColor
    }

    // Face
    Rectangle {
        id: face
        anchors.fill: parent
        radius: root.radius
        color: root.active ? root.activeColor : (root.isPressed ? root.pressedColor : (root.isHovered ? root.hoverColor : root.color))
        border.color: root.borderColor
        border.width: root.borderWidth

        transform: Translate {
            x: root.isPressed ? root.pressOffset : (root.isHovered ? root.hoverOffset : 0)
            y: root.isPressed ? root.pressOffset : (root.isHovered ? root.hoverOffset : 0)
            Behavior on x { NumberAnimation { duration: Theme.durInstant } }
            Behavior on y { NumberAnimation { duration: Theme.durInstant } }
        }

        Behavior on color { ColorAnimation { duration: Theme.durInstant } }

        // Icon
        TextMetrics {
            id: ink
            font: glyph.font
            text: glyph.text
        }

        Text {
            id: glyph
            anchors.centerIn: parent
            anchors.alignWhenCentered: false
            anchors.horizontalCenterOffset: implicitWidth / 2 - (ink.tightBoundingRect.x + ink.tightBoundingRect.width / 2)
            anchors.verticalCenterOffset: implicitHeight / 2 - (baselineOffset + ink.tightBoundingRect.y + ink.tightBoundingRect.height / 2)
            text: root.icon
            font.family: Theme.font
            font.pixelSize: root.iconSize
            color: root.textColor
            visible: root.icon !== "" && root.text === ""
        }

        // Horizontal
        RowLayout {
            anchors.centerIn: parent
            spacing: root.spacing
            visible: root.horizontal && root.text !== ""

            Text {
                text: root.icon
                font.family: Theme.font
                font.pixelSize: root.iconSize
                color: root.textColor
                visible: root.icon !== ""
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: root.text
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: root.textSize
                color: root.textColor
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Vertical
        ColumnLayout {
            anchors.centerIn: parent
            spacing: root.spacing
            visible: !root.horizontal && root.text !== ""

            Text {
                text: root.icon
                font.family: Theme.font
                font.pixelSize: root.iconSize
                color: root.textColor
                visible: root.icon !== ""
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: root.text
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: root.textSize
                color: root.textColor
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }

    // Events
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: root.acceptedButtons
        onClicked: (mouse) => root.clicked(mouse)
    }
}
