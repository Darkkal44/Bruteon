import QtQuick

// Button
Cap {
    id: key

    required property var theme
    property string icon: ""
    property string label: ""
    property real iconSize: 16
    property bool held: false

    signal clicked()

    width: 36
    height: 36
    radius: 10
    depth: 3
    borderWidth: 2
    line: theme.line
    shadow: theme.shadow
    color: theme.base
    push: area.pressed || held ? 0.9 : area.containsMouse ? -0.25 : 0

    Behavior on push { NumberAnimation { duration: 90 } }

    Row {
        anchors.centerIn: parent
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: key.icon !== ""
            text: key.icon
            font.family: key.theme.font
            font.pixelSize: key.iconSize
            color: key.theme.textOn(key.color)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: key.label !== ""
            width: Math.min(implicitWidth, key.width - 52)
            elide: Text.ElideRight
            text: key.label
            textFormat: Text.PlainText
            font.family: key.theme.font
            font.bold: true
            font.pixelSize: 11
            color: key.theme.textOn(key.color)
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: key.clicked()
    }
}
