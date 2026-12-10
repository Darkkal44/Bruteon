import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: taskBoardWidget
    Layout.fillWidth: true
    Layout.preferredHeight: Math.round(animHeight)
    Layout.minimumHeight: 0

    // Config
    required property var panel
    property int selectedTid: 0
    property int editTid: 0
    property bool keyNav: false

    // Sizing
    readonly property int shownCount: panel.taskFilterMode === 1 ? panel.activeCount : (panel.taskFilterMode === 2 ? panel.doneCount : (panel.doneFolded ? panel.activeCount : panel.tasksModel.count))
    readonly property bool loneBar: shownCount === 0 && panel.doneCount > 0 && panel.taskFilterMode === 0
    readonly property real listH: todoList.contentHeight + 6
    readonly property real fixedH: Theme.spLg * 2 + headerBlock.implicitHeight + inputContainerWrapper.implicitHeight + Theme.spMd * 2 + (loneBar ? 24 + Theme.spMd : 0)
    readonly property real bodyH: shownCount === 0 ? (panel.tasksModel.count === 0 ? 200 : 150) : Math.min(listH, Math.max(60, panel.maxBoardHeight - fixedH))
    readonly property real targetHeight: fixedH + bodyH
    property real animHeight: 300

    // Follow
    onAnimHeightChanged: if (animHeight === targetHeight) Qt.callLater(settleList)

    function settleList() {
        if (!todoList.moving && !scrollAnim.running) todoList.returnToBounds()
    }

    FrameAnimation {
        running: taskBoardWidget.animHeight !== taskBoardWidget.targetHeight
        onTriggered: {
            var gap = taskBoardWidget.targetHeight - taskBoardWidget.animHeight
            var ease = 1 - Math.exp(-Math.min(frameTime, 0.034) / 0.05)
            taskBoardWidget.animHeight = Math.abs(gap) < 0.6 ? taskBoardWidget.targetHeight : taskBoardWidget.animHeight + gap * ease
        }
    }

    // Reveal
    property real reveal: 1.0
    Component.onCompleted: animHeight = targetHeight
    opacity: 1 - Math.pow(1 - reveal, 2.2)
    transform: Translate { y: (1 - taskBoardWidget.reveal) * 16 }

    // Switching
    function setFilter(n) {
        if (panel.taskFilterMode === n) return
        panel.taskFilterMode = n
        pinTimer.restart()
    }

    Timer {
        id: pinTimer
        interval: Theme.durMed + 120
    }

    FrameAnimation {
        running: pinTimer.running
        onTriggered: {
            todoList.forceLayout()
            todoList.contentY = todoList.originY - todoList.topMargin
        }
    }

    function toggleFold() {
        panel.doneFolded = !panel.doneFolded
        if (!panel.doneFolded) revealLater(panel.doneHeadTid)
    }

    property int revealTid: 0

    function revealLater(tid) {
        revealTid = tid
        revealTimer.restart()
    }

    Timer {
        id: revealTimer
        interval: Theme.durMed + 40
        onTriggered: taskBoardWidget.revealTask(taskBoardWidget.revealTid)
    }

    function revealTask(tid) {
        var idx = panel.indexOfTid(tid)
        if (idx < 0) return
        todoList.forceLayout()
        if (todoList.contentHeight + todoList.topMargin + todoList.bottomMargin <= todoList.height + 1) {
            todoList.returnToBounds()
            return
        }
        var item = todoList.itemAtIndex(idx)
        if (!item) return
        var top = todoList.contentY
        var goal = top
        if (item.y < top) goal = item.y - todoList.topMargin
        else if (item.y + item.height > top + todoList.height) goal = item.y + item.height - todoList.height + todoList.bottomMargin
        if (goal === top) return
        scrollAnim.to = goal
        scrollAnim.restart()
    }

    Connections {
        target: taskBoardWidget.panel
        function onActiveCountChanged() { taskBoardWidget.keepSelection() }
        function onDoneCountChanged() { taskBoardWidget.keepSelection() }
        function onTaskFilterModeChanged() { taskBoardWidget.keepSelection() }
        function onDoneFoldedChanged() { taskBoardWidget.keepSelection() }
    }

    // Actions
    function visibleTids() {
        var out = []
        for (var i = 0; i < panel.tasksModel.count; i++) {
            var it = panel.tasksModel.get(i)
            if (it.shown) out.push(it.tid)
        }
        return out
    }

    function moveSelection(dir) {
        keyNav = true
        var ids = visibleTids()
        if (ids.length === 0) return
        var cur = ids.indexOf(selectedTid)
        var next = cur < 0 ? (dir > 0 ? 0 : ids.length - 1) : Math.max(0, Math.min(ids.length - 1, cur + dir))
        selectedTid = ids[next]
        var idx = panel.indexOfTid(selectedTid)
        if (idx >= 0) todoList.positionViewAtIndex(idx, ListView.Contain)
    }

    function keepSelection() {
        if (visibleTids().indexOf(selectedTid) < 0) selectedTid = 0
    }

    function toggleSelected() {
        if (!selectedTid) return
        var ids = visibleTids()
        var pos = ids.indexOf(selectedTid)
        panel.toggleTask(selectedTid)
        var after = visibleTids()
        if (after.indexOf(selectedTid) < 0) selectedTid = after.length > 0 ? after[Math.min(pos, after.length - 1)] : 0
    }

    function removeTask(tid) {
        var ids = visibleTids()
        var pos = ids.indexOf(tid)
        var wasSelected = selectedTid === tid
        if (editTid === tid) editTid = 0
        panel.removeTask(tid)
        if (wasSelected) {
            var after = visibleTids()
            selectedTid = after.length > 0 ? after[Math.min(pos, after.length - 1)] : 0
        }
    }

    function removeSelected() {
        if (selectedTid) removeTask(selectedTid)
    }

    function toggleFocus(tid) {
        panel.setFocusTask(AppState.focusTaskId === tid ? 0 : tid)
    }

    function beginEdit(tid) {
        selectedTid = tid
        editTid = tid
    }

    function saveEdit(text) {
        var tid = editTid
        editTid = 0
        if (tid) panel.editTask(tid, text)
    }

    function commitEdit(text) {
        saveEdit(text)
        sidebarFocus()
    }

    function cancelEdit() {
        editTid = 0
        sidebarFocus()
    }

    function sidebarFocus() {
        taskBoardWidget.forceActiveFocus()
    }

    function focusInput() {
        taskInput.forceActiveFocus()
    }

    function handleKey(event) {
        var typing = taskInput.activeFocus || reminderInput.activeFocus || editTid !== 0
        if (event.key === Qt.Key_Down) { moveSelection(1); return true }
        if (event.key === Qt.Key_Up) { moveSelection(-1); return true }
        if (typing) return false
        if (event.key === Qt.Key_N) { focusInput(); return true }
        if (event.key === Qt.Key_Space) { toggleSelected(); return true }
        if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) { removeSelected(); return true }
        if (event.key === Qt.Key_E || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { if (selectedTid) beginEdit(selectedTid); return true }
        if (event.key === Qt.Key_F) { if (selectedTid) toggleFocus(selectedTid); return true }
        if (event.key === Qt.Key_P) { if (selectedTid) panel.cyclePriority(selectedTid); return true }
        return false
    }

    KeycapShadow {
        id: taskBoardShadow
        offset: 3
        radius: Theme.rCard
        z: -2
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.8
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spLg
            spacing: Theme.spMd

            // Header
            ColumnLayout {
                id: headerBlock
                Layout.fillWidth: true
                spacing: Theme.spSm

                RowLayout {
                    id: widgetHeader
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    spacing: Theme.spSm

                    RowLayout {
                        spacing: Theme.spSm
                        Layout.alignment: Qt.AlignVCenter

                        // Badge
                        Item {
                            width: 22
                            height: 22
                            Layout.alignment: Qt.AlignVCenter

                            KeycapShadow {
                                offset: 1.2
                                radius: Theme.rChip
                            }

                            Rectangle {
                                id: fill21
                                anchors.fill: parent
                                radius: Theme.rChip
                                color: Theme.peach
                                border.color: Theme.line
                                border.width: 1.2

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰏫"
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    color: Theme.textOn(fill21.color)
                                }
                            }
                        }

                        Text {
                            text: "Tasks"
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsTitle
                            color: Theme.ink
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Filters
                    Segmented {
                        Layout.alignment: Qt.AlignVCenter
                        model: ["All", panel.activeCount > 0 ? "Active " + panel.activeCount : "Active", panel.doneCount > 0 ? "Done " + panel.doneCount : "Done"]
                        currentIndex: panel.taskFilterMode
                        onPicked: (i) => taskBoardWidget.setFilter(i)
                    }
                }

                // Progress
                Rectangle {
                    visible: panel.tasksModel.count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 5
                    radius: 2.5
                    color: Theme.withAlpha(Theme.ink, 0.10)

                    Rectangle {
                        height: parent.height
                        width: panel.tasksModel.count > 0 ? parent.width * (panel.doneCount / panel.tasksModel.count) : 0
                        radius: 2.5
                        color: Theme.mint
                        border.color: Theme.line
                        border.width: width > 1 ? 1 : 0
                        Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
                    }
                }
            }

            // Input
            Item {
                id: inputContainerWrapper
                Layout.fillWidth: true
                implicitHeight: inputLayout.implicitHeight + 10

                property bool showReminder: false
                readonly property var parsed: panel.parseDateTimeStr(reminderInput.text)

                Behavior on implicitHeight {
                    NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic }
                }

                function setReminder(txt) {
                    inputContainerWrapper.showReminder = true
                    reminderInput.text = txt
                }

                function addNow() {
                    if (taskInput.text.trim() === "") return
                    if (panel.taskFilterMode === 2) panel.taskFilterMode = 0
                    var tid = panel.addTask(taskInput.text.trim(), reminderInput.text.trim(), 0)
                    taskBoardWidget.revealLater(tid)
                    taskInput.forceActiveFocus()
                    taskInput.text = ""
                    reminderInput.text = ""
                    inputContainerWrapper.showReminder = false
                    taskBoardWidget.selectedTid = 0
                }

                KeycapShadow {
                    offset: 2
                    radius: Theme.rCard
                }

                Rectangle {
                    id: inputContainer
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: Theme.base
                    border.color: Theme.line
                    border.width: 1.5
                    clip: true

                    ColumnLayout {
                        id: inputLayout
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: Theme.spMd; anchors.rightMargin: Theme.spSm
                        anchors.topMargin: Theme.spXs
                        spacing: Theme.spXs

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            spacing: 6

                            TextField {
                                id: taskInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                padding: 0
                                topPadding: 2
                                bottomPadding: 0
                                verticalAlignment: TextInput.AlignVCenter
                                placeholderText: "What needs to be done?"
                                font.family: Theme.font
                                font.pixelSize: Theme.fsBody
                                font.bold: true
                                color: Theme.ink
                                placeholderTextColor: Theme.withAlpha(Theme.ink, 0.40)
                                background: Item {}
                                selectByMouse: true
                                onAccepted: inputContainerWrapper.addNow()
                                Keys.onPressed: (event) => {
                                    if (event.key === Qt.Key_Escape) {
                                        panel.closePanel(true);
                                        event.accepted = true;
                                    }
                                }
                            }

                            // Hint
                            Item {
                                visible: !taskInput.activeFocus && taskInput.text === ""
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 18
                                Layout.alignment: Qt.AlignVCenter
                                opacity: 0.7

                                KeycapShadow {
                                    offset: 1
                                    radius: 4
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 4
                                    color: Theme.base
                                    border.color: Theme.line
                                    border.width: 1.2

                                    Text {
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: -0.5
                                        text: "N"
                                        font.family: Theme.fontBold; font.weight: Font.Bold
                                        font.pixelSize: Theme.fsCaption
                                        color: Theme.ink
                                    }
                                }
                            }

                            KeycapButton {
                                width: 24
                                height: 24
                                radius: Theme.rChip
                                shadowOffset: 1.2
                                icon: "󰥔"
                                iconSize: 11
                                active: inputContainerWrapper.showReminder
                                color: Theme.base
                                activeColor: Theme.lavender
                                hoverColor: Theme.lavender
                                onClicked: {
                                    inputContainerWrapper.showReminder = !inputContainerWrapper.showReminder
                                    if (!inputContainerWrapper.showReminder) reminderInput.text = ""
                                    else reminderInput.forceActiveFocus()
                                }
                            }

                            KeycapButton {
                                width: 24
                                height: 24
                                radius: Theme.rChip
                                shadowOffset: 1.2
                                icon: "󰐕"
                                iconSize: 12
                                color: Theme.peach
                                hoverColor: Theme.mint
                                onClicked: inputContainerWrapper.addNow()
                            }
                        }

                        // Reminder
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            visible: inputContainerWrapper.showReminder
                            opacity: inputContainerWrapper.showReminder ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                            Text {
                                text: "󰥔"
                                font.family: Theme.font
                                font.pixelSize: 10
                                color: Theme.ink
                                opacity: Theme.muted
                            }

                            TextField {
                                id: reminderInput
                                Layout.fillWidth: true
                                placeholderText: "e.g. 5:00 PM, in 10m, friday"
                                font.family: Theme.font
                                font.pixelSize: Theme.fsSmall
                                color: Theme.ink
                                placeholderTextColor: Theme.withAlpha(Theme.ink, 0.45)
                                background: Item {}
                                selectByMouse: true
                                onAccepted: inputContainerWrapper.addNow()
                                Keys.onPressed: (event) => {
                                    if (event.key === Qt.Key_Escape) {
                                        panel.closePanel(true);
                                        event.accepted = true;
                                    }
                                }
                            }
                        }

                        // Chips
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 5
                            spacing: Theme.spXs
                            visible: inputContainerWrapper.showReminder
                            opacity: inputContainerWrapper.showReminder ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                            Repeater {
                                model: [
                                    { label: "in 1h", val: "in 1h" },
                                    { label: "Tonight", val: "tonight" },
                                    { label: "Tomorrow", val: "tomorrow" }
                                ]
                                delegate: Item {
                                    implicitWidth: quickChip.implicitWidth
                                    implicitHeight: 18

                                    TaskChip {
                                        id: quickChip
                                        text: modelData.label
                                        color: reminderInput.text === modelData.val ? Theme.lavender : Theme.base
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: inputContainerWrapper.setReminder(modelData.val)
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                visible: reminderInput.text.trim() !== ""
                                text: inputContainerWrapper.parsed ? "→ " + panel.formatDateTime(inputContainerWrapper.parsed) : "→ no time found"
                                font.family: Theme.font
                                font.pixelSize: Theme.fsCaption
                                font.bold: true
                                color: Theme.ink
                                opacity: inputContainerWrapper.parsed ? 0.75 : 0.45
                            }
                        }
                    }
                }
            }

            // List
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: taskBoardWidget.shownCount > 0

                ListView {
                    id: todoList
                    anchors.fill: parent
                    model: panel.tasksModel
                    spacing: 0
                    clip: true
                    cacheBuffer: 6000
                    topMargin: 3
                    bottomMargin: 3
                    leftMargin: 4
                    rightMargin: 5

                    // Scrollbar
                    ScrollBar.vertical: ScrollBar {
                        id: vBar
                        policy: ScrollBar.AsNeeded
                        width: 3

                        contentItem: Rectangle {
                            implicitWidth: 3
                            radius: 1.5
                            color: Theme.ink
                            opacity: (todoList.moving || vBar.active || vBar.hovered) ? 0.45 : 0.0
                            Behavior on opacity { NumberAnimation { duration: Theme.durMed } }
                        }
                    }

                    // Transitions
                    displaced: Transition {
                        NumberAnimation { properties: "y"; duration: Theme.durMed; easing.type: Easing.OutCubic }
                    }

                    move: Transition {
                        NumberAnimation { properties: "y"; duration: Theme.durMed; easing.type: Easing.OutCubic }
                    }

                    NumberAnimation {
                        id: scrollAnim
                        target: todoList
                        property: "contentY"
                        duration: Theme.durMed
                        easing.type: Easing.OutCubic
                    }

                    delegate: TaskRow {
                        board: taskBoardWidget
                        panel: taskBoardWidget.panel
                    }
                }
            }

            // Empty
            Item {
                id: emptyStateContainer
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: taskBoardWidget.shownCount === 0
                opacity: appear
                property real appear: 1.0
                onVisibleChanged: if (visible) emptyIn.restart()
                NumberAnimation { id: emptyIn; target: emptyStateContainer; property: "appear"; from: 0.0; to: 1.0; duration: Theme.durSlow; easing.type: Easing.OutQuad }
                readonly property bool noTasks: panel.tasksModel.count === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    width: parent.width

                    // Sticker
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 104
                        Layout.preferredHeight: 66
                        Layout.bottomMargin: 8

                        Item {
                            x: 76
                            y: 2
                            width: 12
                            height: 12
                            rotation: 14

                            KeycapShadow {
                                offset: 1.5
                                radius: 3
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 3
                                color: Theme.peach
                                border.color: Theme.line
                                border.width: 1.2
                            }
                        }

                        Item {
                            x: 10
                            y: 42
                            width: 10
                            height: 10

                            KeycapShadow {
                                offset: 1.5
                                radius: Theme.rChip
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.rChip
                                color: Theme.lavender
                                border.color: Theme.line
                                border.width: 1.2
                            }
                        }

                        Item {
                            anchors.centerIn: parent
                            width: 54
                            height: 54
                            rotation: -6

                            KeycapShadow {
                                target: tileFace
                                offset: 3
                                radius: Theme.rPanel
                            }

                            Rectangle {
                                id: tileFace
                                anchors.fill: parent
                                radius: Theme.rPanel
                                color: Theme.mint
                                border.color: Theme.line
                                border.width: 1.8

                                Text {
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: 0.5
                                    text: panel.taskFilterMode === 2 ? "󰄱" : ""
                                    font.family: Theme.font
                                    font.pixelSize: 24
                                    font.bold: true
                                    color: Theme.textOn(tileFace.color)
                                }
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: panel.taskFilterMode === 2 ? "Nothing finished yet" : (panel.taskFilterMode === 1 && !emptyStateContainer.noTasks ? "Nothing active" : "You're all caught up")
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsTitle
                        color: Theme.ink
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 230
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: panel.taskFilterMode === 2 ? "Check a task off and it will show up here." : (emptyStateContainer.noTasks ? "Nothing left to do. Add a task, or start a focus session." : (panel.taskFilterMode === 1 ? "Everything on your list is done." : panel.doneCount + " completed " + (panel.doneCount === 1 ? "task is" : "tasks are") + " tucked away below."))
                        font.family: Theme.font
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                        opacity: 0.6
                    }

                    RowLayout {
                        visible: emptyStateContainer.noTasks
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 8
                        spacing: Theme.spSm

                        KeycapButton {
                            width: 108
                            height: 30
                            radius: Theme.rCard
                            shadowOffset: 2
                            icon: "󰐕"
                            text: "Add a task"
                            iconSize: 11
                            textSize: Theme.fsSmall
                            color: Theme.peach
                            hoverColor: Theme.mint
                            onClicked: taskBoardWidget.focusInput()
                        }

                        KeycapButton {
                            width: 88
                            height: 30
                            radius: Theme.rCard
                            shadowOffset: 2
                            icon: "󰐊"
                            text: "Focus"
                            iconSize: 10
                            textSize: Theme.fsSmall
                            color: Theme.base
                            hoverColor: Theme.lavender
                            onClicked: panel.startFocus()
                        }
                    }
                }
            }

            // Completed
            DoneBar {
                id: doneBar
                board: taskBoardWidget
                panel: taskBoardWidget.panel
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 24
                visible: taskBoardWidget.loneBar
            }
        }
    }
}
