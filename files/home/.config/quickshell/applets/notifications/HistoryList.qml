import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Widgets
import "../../components"
import "../../services"

// Root
ListView {
    id: historyList
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 0
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    visible: historyModel.count > 0
    model: historyModel
    snapMode: ListView.SnapToItem
    readonly property real rowH: 78

    // Config
    required property var panel
    required property var historyModel
    required property var saveHistoryTimer


    add: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.95; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutBack }
        }
    }

    remove: Transition {
        SequentialAnimation {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; to: 0.95; duration: Theme.durFast; easing.type: Easing.OutCubic }
            }
            NumberAnimation { property: "height"; to: 0; duration: Theme.durMed; easing.type: Easing.InOutCubic }
        }
    }
    displaced: Transition {
        ParallelAnimation {
            NumberAnimation { property: "y"; duration: Theme.durSlow; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; to: 1.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
        }
    }

    // Delegate
    delegate: Item {
        id: histWrapper
        width: historyList.width
        height: historyList.rowH

        property bool isHovered: itemHoverArea.containsMouse
        property bool isPressed: itemHoverArea.pressed

        KeycapShadow {
            target: histCard
            offset: 2
            radius: Theme.rCard
        }

        Rectangle {
            id: histCard
            anchors.fill: parent
            anchors.leftMargin: 2
            anchors.topMargin: 2
            anchors.rightMargin: Theme.spXs
            anchors.bottomMargin: Theme.spXs
            radius: Theme.rCard
            color: Theme.base
            border.color: Theme.line
            border.width: 1.5

            transform: Translate {
                x: histWrapper.isPressed ? 2 : (histWrapper.isHovered ? -1 : 0)
                y: histWrapper.isPressed ? 2 : (histWrapper.isHovered ? -1 : 0)

                Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                Behavior on y { NumberAnimation { duration: Theme.durInstant } }
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.rCard
                color: Theme.peach
                opacity: histWrapper.isPressed ? 0.25 : (histWrapper.isHovered ? 0.12 : 0.0)
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            }

            RowLayout {
                id: detailsLayout
                anchors {
                    fill: parent
                    leftMargin: 10
                    rightMargin: 12
                    topMargin: 8
                    bottomMargin: 8
                }
                spacing: Theme.spMd

                Rectangle {
                    id: histIconContainer
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    Layout.alignment: Qt.AlignVCenter

                    radius: Theme.rCard
                    color: Theme.container
                    border.color: Theme.line
                    border.width: 1.2

                    Image {
                        id: histAppImg
                        anchors.fill: parent
                        anchors.margins: Theme.spXs
                        source: model.image !== "" ? model.image : ""
                        fillMode: Image.PreserveAspectFit
                        visible: Theme.software
                    }

                    Rectangle {
                        id: histAppImgMask
                        anchors.fill: histAppImg
                        radius: Theme.rChip
                        visible: false
                    }

                    OpacityMask {
                        anchors.fill: histAppImg
                        source: histAppImg
                        maskSource: histAppImgMask
                        visible: !Theme.software && model.image !== ""
                        z: 1
                    }

                    IconImage {
                        anchors.fill: parent
                        anchors.margins: 6
                        source: panel.iconSource(model.icon)
                        visible: model.image === "" && source != ""
                        z: 2
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰂚"
                        font.family: Theme.font
                        font.pixelSize: 18
                        color: Theme.ink
                        visible: model.image === "" && panel.iconSource(model.icon) === ""
                        z: 2
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: {
                                var name = model.appName || "System";
                                return name.toUpperCase();
                            }
                            font.family: Theme.fontMedium; font.weight: Font.Medium
                            font.pixelSize: Theme.fsCaption
                            font.letterSpacing: 0.5
                            color: Theme.ink
                            opacity: Theme.muted
                        }

                        Item { Layout.fillWidth: true }

                        Item {
                            Layout.preferredWidth: Math.max(timeText.implicitWidth, 20)
                            Layout.preferredHeight: 20

                            Text {
                                id: timeText
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: Settings.reformatTime(model.time)
                                font.family: Theme.font
                                font.pixelSize: Theme.fsCaption
                                color: Theme.ink
                                opacity: histWrapper.isHovered ? 0.0 : 0.6
                                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                            }

                            KeycapButton {
                                width: 20
                                height: 20
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 4
                                icon: ""
                                iconSize: 9
                                color: Theme.base
                                hoverColor: Theme.rose
                                scale: histWrapper.isHovered ? 1.0 : 0.0
                                visible: scale > 0.01
                                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                                onClicked: {
                                    if (index >= 0 && index < historyModel.count) {
                                        historyModel.remove(index);
                                        saveHistoryTimer.restart();
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: model.summary || ""
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsTitle
                        color: Theme.ink
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        Layout.fillWidth: true
                        text: model.body || ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                        opacity: 0.7
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }
            }

            MouseArea {
                id: itemHoverArea
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }
        }
    }
}
