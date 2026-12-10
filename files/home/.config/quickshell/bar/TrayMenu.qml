import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.services
import qs.components

// Root
PopupWindow {
    id: popup

    // State
    property Item anchorItem: null
    property var rootMenu: null
    property var stack: []
    readonly property var current: stack.length > 0 ? stack[stack.length - 1] : rootMenu
    property bool shown: false

    color: "transparent"
    visible: false
    implicitWidth: 240
    implicitHeight: Math.min(560, body.implicitHeight + 12 + 2 * 2 + 6)

    anchor.item: anchorItem
    anchor.rect.x: anchorItem ? anchorItem.width / 2 - implicitWidth / 2 : 0
    anchor.rect.y: anchorItem ? anchorItem.height + 14 : 0

    function open(item, menu) {
        if (visible && rootMenu === menu) { close(); return; }
        anchorItem = item;
        rootMenu = menu;
        stack = [];
        visible = true;
        shown = true;
    }

    function close() {
        shown = false;
        hideTimer.restart();
    }

    function push(entry) {
        var s = stack.slice(); s.push(entry); stack = s;
    }

    function pop() {
        var s = stack.slice(); s.pop(); stack = s;
    }

    Timer {
        id: hideTimer
        interval: Theme.durFast
        onTriggered: if (!popup.shown) { popup.visible = false; popup.stack = []; }
    }

    HyprlandFocusGrab {
        windows: [ popup ]
        active: popup.visible && popup.shown
        onCleared: popup.close()
    }

    QsMenuOpener {
        id: opener
        menu: popup.current
    }

    // Card
    Item {
        id: card
        width: popup.implicitWidth - 6
        height: popup.implicitHeight - 6
        opacity: popup.shown ? 1 : 0
        scale: popup.shown ? 1 : 0.95
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

        KeycapShadow { offset: 4; radius: Theme.rCard }

        Rectangle {
            anchors.fill: parent
            radius: Theme.rCard
            color: Theme.base
            border.color: Theme.lineOuter
            border.width: 2
            clip: true

            Flickable {
                anchors.fill: parent
                anchors.margins: 6
                contentHeight: body.implicitHeight
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: body
                    width: parent.width
                    spacing: 2

                    // Back
                    MenuRow {
                        visible: popup.stack.length > 0
                        label: "Back"
                        lead: "󰁍"
                        muted: true
                        onPicked: popup.pop()
                    }

                    Rectangle {
                        visible: popup.stack.length > 0
                        width: parent.width; height: 1.5
                        color: Theme.line
                        opacity: Theme.isDark ? 0.9 : 0.15
                    }

                    Repeater {
                        model: opener.children
                        delegate: Item {
                            id: entryWrap
                            required property var modelData
                            width: body.width
                            height: modelData.isSeparator ? 9 : row.height

                            Rectangle {
                                visible: entryWrap.modelData.isSeparator
                                anchors.centerIn: parent
                                width: parent.width - 12; height: 1.5
                                color: Theme.line
                                opacity: Theme.isDark ? 0.9 : 0.15
                            }

                            MenuRow {
                                id: row
                                visible: !entryWrap.modelData.isSeparator
                                label: entryWrap.modelData.text
                                iconSource: entryWrap.modelData.icon
                                enabled: entryWrap.modelData.enabled
                                chevron: entryWrap.modelData.hasChildren
                                checkable: entryWrap.modelData.buttonType !== QsMenuButtonType.None
                                radio: entryWrap.modelData.buttonType === QsMenuButtonType.RadioButton
                                checked: entryWrap.modelData.checkState === Qt.Checked
                                onPicked: {
                                    if (entryWrap.modelData.hasChildren) {
                                        popup.push(entryWrap.modelData);
                                    } else {
                                        entryWrap.modelData.triggered();
                                        popup.close();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Row
    component MenuRow: Item {
        id: mr
        property string label: ""
        property string lead: ""
        property string iconSource: ""
        property bool chevron: false
        property bool checkable: false
        property bool radio: false
        property bool checked: false
        property bool muted: false
        signal picked()

        width: body.width
        height: 30

        Rectangle {
            anchors.fill: parent
            radius: Theme.rChip
            color: Theme.peach
            border.color: Theme.line
            border.width: 1.2
            opacity: hit.containsMouse && mr.enabled ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durInstant } }
        }

        readonly property color fg: hit.containsMouse && mr.enabled ? Theme.textOn(Theme.peach) : Theme.ink

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spSm
            opacity: mr.enabled ? (mr.muted ? Theme.muted : 1) : Theme.faint

            // Check
            Rectangle {
                visible: mr.checkable
                width: 14; height: 14
                radius: mr.radio ? 7 : 4
                anchors.verticalCenter: parent.verticalCenter
                color: mr.checked ? Theme.mint : "transparent"
                border.color: mr.fg
                border.width: 1.5
                Text {
                    anchors.centerIn: parent
                    visible: mr.checked && !mr.radio
                    text: "󰄬"
                    font.family: Theme.font
                    font.pixelSize: 10
                    color: Theme.textOn(Theme.mint)
                }
            }

            IconImage {
                visible: mr.iconSource !== "" && !mr.checkable
                source: mr.iconSource
                implicitSize: 16
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                visible: mr.lead !== ""
                text: mr.lead
                font.family: Theme.font
                font.pixelSize: 13
                color: mr.fg
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                width: Math.min(implicitWidth, mr.width - 64)
                text: mr.label.replace(/_(?=\w)/, "")
                font.family: Theme.fontMedium; font.weight: Font.Medium
                font.pixelSize: Theme.fsBody
                color: mr.fg
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Text {
            visible: mr.chevron
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅂"
            font.family: Theme.font
            font.pixelSize: 13
            color: mr.fg
            opacity: Theme.muted
        }

        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: mr.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (mr.enabled) mr.picked()
        }
    }
}
