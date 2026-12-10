import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: row

    // Config
    required property var model
    required property int index
    required property var board
    required property var panel

    readonly property int tid: model.tid
    readonly property bool isSelected: board.selectedTid === tid
    readonly property bool isFocusTask: AppState.focusTaskId === tid
    readonly property bool editing: board.editTid === tid
    readonly property bool laterNeeded: panel.groupFirst.overdue !== undefined || panel.groupFirst.today !== undefined
    readonly property bool showHeader: !!model.shown && model.group !== "done" && (model.group !== "tasks" || laterNeeded) && panel.groupFirst[model.group] === tid
    readonly property real headerH: showHeader ? 20 : 0
    readonly property bool doneHead: panel.doneHeadTid === tid
    readonly property real doneH: doneHead ? 30 : 0
    readonly property color prioColor: model.priority === 3 ? Theme.rose : (model.priority === 2 ? Theme.peach : (model.priority === 1 ? Theme.mint : "transparent"))
    readonly property bool hovered: hover.hovered
    readonly property bool focused: isFocusTask && !model.completed
    readonly property bool late: model.group === "overdue" && !model.completed
    readonly property bool hasMeta: model.reminder !== "" || model.sessions > 0 || focused

    width: ListView.view ? ListView.view.width - ListView.view.leftMargin - ListView.view.rightMargin : 300
    readonly property real cardH: Math.max(44, content.implicitHeight + 18)
    readonly property real fullH: doneH + (model.shown ? headerH + cardH + 6 : 0)
    property real appear: 1.0
    property real frozenH: 0
    property bool leaving: false
    readonly property bool resizing: appear < 1.0 || Math.abs(height - fullH) > 0.5

    height: (leaving ? frozenH : fullH) * appear
    visible: height > 0.5

    Behavior on height { enabled: !addAnim.running && !removeAnim.running; NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
    // Entry
    ListView.onAdd: addAnim.start()
    ListView.onRemove: {
        frozenH = height
        leaving = true
        removeAnim.start()
    }

    NumberAnimation {
        id: addAnim
        target: row
        property: "appear"
        from: 0.0
        to: 1.0
        duration: Theme.durMed
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: removeAnim
        PropertyAction { target: row; property: "ListView.delayRemove"; value: true }
        NumberAnimation { target: row; property: "appear"; to: 0.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
        PropertyAction { target: row; property: "ListView.delayRemove"; value: false }
    }

    // Intent
    property bool dwelled: false

    onHoveredChanged: {
        if (hovered) {
            board.keyNav = false
            dwell.restart()
        } else {
            dwell.stop()
            dwelled = false
        }
    }

    Timer {
        id: dwell
        interval: 130
        onTriggered: row.dwelled = true
    }

    onEditingChanged: {
        if (editing) {
            editField.text = model.text
            editField.forceActiveFocus()
            editField.selectAll()
        }
    }

    Component.onCompleted: if (editing) editField.text = model.text

    Connections {
        target: row.panel
        function onIsReadyChanged() {
            if (!row.panel.isReady && row.editing) row.board.saveEdit(editField.text)
        }
    }

    // Completed
    Loader {
        active: row.doneHead
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 2
        height: 24
        sourceComponent: DoneBar {
            board: row.board
            panel: row.panel
        }
    }

    // Section
    Row {
        visible: row.showHeader
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.top: parent.top
        height: 16
        spacing: 6

        Rectangle {
            width: 6
            height: 6
            radius: 3
            anchors.verticalCenter: parent.verticalCenter
            color: model.group === "overdue" ? Theme.rose : (model.group === "today" ? Theme.peach : Theme.lavender)
            border.color: Theme.line
            border.width: 1
        }

        Text {
            text: model.group === "overdue" ? "OVERDUE" : (model.group === "today" ? "TODAY" : "LATER")
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 1.0
            color: Theme.ink
            opacity: 0.6
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Card
    Item {
        id: viewport
        anchors.fill: parent
        anchors.leftMargin: -4
        anchors.rightMargin: -5
        anchors.topMargin: row.doneH + row.headerH
        clip: row.resizing

    Item {
        id: cardBox
        x: 4
        width: parent.width - 9
        height: row.cardH
        visible: model.shown || (row.resizing && row.height - row.doneH > 10)

        HoverHandler { id: hover }

        KeycapShadow {
            target: taskCard
            offset: 2
            radius: Theme.rChip
            z: -1
        }

        Rectangle {
            id: taskCard
            anchors.fill: parent
            radius: Theme.rChip
            property real wash: cardMouse.pressed ? 0.14 : (row.focused ? 0.10 : (row.hovered && !model.completed ? 0.05 : 0.0))
            color: Qt.tint(model.completed ? Theme.container : Theme.base, Theme.withAlpha(row.focused ? Theme.peach : Theme.ink, wash))
            Behavior on wash { NumberAnimation { duration: Theme.durFast } }
            border.color: Theme.line
            border.width: 1.4
            antialiasing: true

            transform: Translate {
                x: cardMouse.pressed ? 2 : (row.hovered ? -1 : 0)
                y: cardMouse.pressed ? 2 : (row.hovered ? -1 : 0)
                Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                Behavior on y { NumberAnimation { duration: Theme.durInstant } }
            }

            // Selection
            Rectangle {
                anchors.fill: parent
                anchors.margins: -2
                radius: Theme.rCard
                color: "transparent"
                border.color: Theme.peach
                border.width: 2
                opacity: row.isSelected ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            }

            // Priority
            Rectangle {
                x: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: parent.height - 14
                radius: 1.5
                color: row.focused && model.priority === 0 ? Theme.peach : row.prioColor
                opacity: model.completed ? 0.4 : 1.0
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }

            MouseArea {
                id: cardMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: if (board.editTid && !row.editing) board.sidebarFocus()
                onClicked: {
                    if (row.editing) return
                    board.selectedTid = row.tid
                    clickTimer.restart()
                }
                onDoubleClicked: {
                    clickTimer.stop()
                    board.beginEdit(row.tid)
                }
            }

            Timer {
                id: clickTimer
                interval: 230
                onTriggered: panel.toggleTask(row.tid)
            }

            RowLayout {
                id: content
                anchors.fill: parent
                anchors.leftMargin: Theme.spLg
                anchors.rightMargin: Theme.spSm
                anchors.topMargin: Theme.spXs
                anchors.bottomMargin: Theme.spXs
                spacing: Theme.spSm

                // Check
                Item {
                    id: checkKeycap
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    Layout.alignment: Qt.AlignVCenter
                    property real pop: 1.0
                    scale: pop * (checkMouse.pressed ? 0.9 : 1.0)
                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }

                    SequentialAnimation {
                        id: popAnim
                        NumberAnimation { target: checkKeycap; property: "pop"; to: 1.2; duration: Theme.durInstant; easing.type: Easing.OutCubic }
                        NumberAnimation { target: checkKeycap; property: "pop"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
                    }

                    Rectangle {
                        id: box
                        anchors.fill: parent
                        radius: 6
                        color: model.completed ? Theme.mint : Theme.withAlpha(Theme.mint, checkMouse.containsMouse ? 0.25 : 0)
                        border.color: model.completed ? Theme.line : (checkMouse.containsMouse ? Theme.mint : Theme.withAlpha(Theme.ink, 0.4))
                        border.width: 1.5
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰄬"
                            font.family: Theme.font
                            font.pixelSize: 12
                            color: model.completed ? Theme.textOn(Theme.mint) : Theme.ink
                            opacity: model.completed ? 1.0 : (checkMouse.containsMouse ? 0.7 : 0.0)
                        }
                    }

                    MouseArea {
                        id: checkMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!model.completed) popAnim.restart()
                            clickTimer.stop()
                            panel.toggleTask(row.tid)
                        }
                    }
                }

                // Body
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3

                    Text {
                        visible: !row.editing
                        text: model.text
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsBody
                        font.strikeout: model.completed
                        color: Theme.ink
                        opacity: model.completed ? 0.45 : 1.0
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    }

                    TextField {
                        id: editField
                        visible: row.editing
                        Layout.fillWidth: true
                        padding: 0
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsBody
                        color: Theme.ink
                        background: Item {}
                        selectByMouse: true
                        onActiveFocusChanged: if (!activeFocus && row.editing) board.saveEdit(text)
                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                board.commitEdit(text)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Escape) {
                                board.cancelEdit()
                                event.accepted = true
                            }
                        }
                    }

                    // Meta
                    Row {
                        Layout.fillWidth: true
                        visible: row.hasMeta
                        spacing: Theme.spMd

                        Repeater {
                            model: [
                                { shown: row.model.reminder !== "", icon: "󰥔", text: (row.late ? "Overdue · " : "") + row.panel.reminderLabel(row.model.reminderTime, row.model.reminder, row.panel.dayKey) + (row.model.reminderNotified ? " · sent" : ""), tint: row.late ? Theme.rose : Theme.lavender, strong: row.late },
                                { shown: row.focused, icon: "󱎫", text: "Focusing", tint: Theme.peach, strong: true },
                                { shown: row.model.sessions > 0, icon: "󰄉", text: row.model.sessions + (row.model.sessions === 1 ? " session" : " sessions"), tint: Theme.ink, strong: false }
                            ]
                            delegate: Row {
                                required property var modelData
                                readonly property color shade: Theme.isDark ? modelData.tint : Theme.ink
                                visible: modelData.shown
                                spacing: Theme.spXs

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: parent.modelData.icon
                                    font.family: Theme.font
                                    font.pixelSize: 10
                                    color: parent.shade
                                    opacity: row.model.completed ? 0.4 : 0.9
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: parent.modelData.text
                                    textFormat: Text.PlainText
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fsSmall
                                    color: parent.modelData.strong ? parent.shade : Theme.ink
                                    opacity: row.model.completed ? 0.35 : (parent.modelData.strong ? 1.0 : 0.6)
                                }
                            }
                        }
                    }
                }
            }

            // Actions
            Item {
                id: actions
                readonly property bool wanted: (row.dwelled || (row.isSelected && row.board.keyNav)) && !row.editing
                property real slide: wanted ? 1.0 : 0.0
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 2
                width: 96
                clip: true
                visible: slide > 0.001
                Behavior on slide { NumberAnimation { duration: actions.wanted ? Theme.durMed : Theme.durInstant; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.rChip - 1
                    opacity: actions.slide
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Theme.withAlpha(taskCard.color, 0) }
                        GradientStop { position: 0.35; color: taskCard.color }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spSm - 2 - (1 - actions.slide) * (width + Theme.spSm)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spXs

                    KeycapButton {
                        width: 20
                        height: 20
                        radius: 4
                        shadowOffset: 1.0
                        icon: "󰐊"
                        iconSize: 10
                        active: row.isFocusTask
                        color: row.isFocusTask ? Theme.peach : Theme.base
                        hoverColor: Theme.peach
                        visible: !model.completed
                        onClicked: board.toggleFocus(row.tid)
                    }

                    KeycapButton {
                        width: 20
                        height: 20
                        radius: 4
                        shadowOffset: 1.0
                        icon: "󰈻"
                        iconSize: 10
                        color: model.priority > 0 ? row.prioColor : Theme.base
                        hoverColor: Theme.lavender
                        onClicked: panel.cyclePriority(row.tid)
                    }

                    KeycapButton {
                        width: 20
                        height: 20
                        radius: 4
                        shadowOffset: 1.0
                        icon: "󰆴"
                        iconSize: 10
                        color: Theme.base
                        hoverColor: Theme.rose
                        onClicked: board.removeTask(row.tid)
                    }
                }
            }
        }
    }
    }
}
