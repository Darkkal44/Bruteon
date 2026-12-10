import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import "../components"
import "../services"
import "./notifications"

ShellRoot {
    id: root

    property bool isReady: false
    property var activeNotificationQueue: []
    property var groups: ({})
    property int groupTick: 0
    property int nextUid: 0

    function clearHistoryImage(uid) {
        for (var i = 0; i < historyModel.count; i++) {
            if (historyModel.get(i).uid === uid) {
                historyModel.setProperty(i, "image", "");
                return;
            }
        }
    }

    function iconSource(name) {
        if (!name) return "";
        if (name.indexOf("/") === 0) return "file://" + name;
        if (name.indexOf("://") !== -1) return name;
        return Quickshell.iconPath(name, true);
    }

    // State
    Connections {
        target: AppState
        function onNotificationsOpenChanged() {
            if (AppState.notificationsOpen) {
                root.isReady = true;
                AppState.hasUnreadDndNotifs = false;
            } else if (root.isReady) {
                root.closeSidebar();
            }
        }
    }

    function closeSidebar() {
        if (!root.isReady) return;
        root.isReady = false;
        AppState.notificationsOpen = false;
    }

    // Motion
    SidebarMotion {
        id: motion
        open: root.isReady
        direction: 1
    }

    Component.onCompleted: {
        if (AppState.notificationsOpen) {
            root.isReady = true;
            AppState.hasUnreadDndNotifs = false;
        }
    }

    ListModel {
        id: historyModel
    }

    // History
    FileView {
        id: historyFile
        path: Quickshell.env("HOME") + "/.config/quickshell/data/notification_history.json"
        onAdapterUpdated: historyFile.writeAdapter()

        onLoaded: {
            if (historyAdapter.notifications && historyAdapter.notifications.length > 0) {
                historyModel.clear();
                for (var i = 0; i < historyAdapter.notifications.length; i++) {
                    var n = Object.assign({}, historyAdapter.notifications[i]);
                    n.uid = -1;
                    if (String(n.image || "").indexOf("image://qsimage") === 0) n.image = "";
                    historyModel.append(n);
                }
            }
        }

        onLoadFailed: {
            historyAdapter.notifications = [];
        }

        JsonAdapter {
            id: historyAdapter
            property var notifications: []
        }
    }

    Timer {
        id: saveHistoryTimer
        interval: 300
        running: false
        repeat: false
        onTriggered: {
            root.syncHistoryToFile();
        }
    }

    function syncHistoryToFile() {
        var arr = [];
        for (var i = 0; i < historyModel.count; i++) {
            var item = historyModel.get(i);
            arr.push({
                "appName": item.appName || "",
                "summary": item.summary || "",
                "body": item.body || "",
                "icon": item.icon || "",
                "image": String(item.image || "").indexOf("image://qsimage") === 0 ? "" : (item.image || ""),
                "urgency": item.urgency !== undefined ? item.urgency : 1,
                "time": item.time || ""
            });
        }
        historyAdapter.notifications = arr;
        historyFile.writeAdapter();
    }

    function clearHistory() {
        historyModel.clear();
        historyAdapter.notifications = [];
        AppState.hasUnreadDndNotifs = false;
        historyFile.writeAdapter();
    }

    // Server
    NotificationServer {
        id: notifServer
        bodySupported: true
        imageSupported: true
        actionsSupported: true
        onNotification: (notification) => {
            // Grouping
            var appKey = notification.appName || "System";
            var leader = null;
            if (!AppState.dnd) {
                for (var li = 0; li < root.activeNotificationQueue.length; li++) {
                    var cand = root.activeNotificationQueue[li];
                    if (cand && cand.tracked && !cand.isBeingDismissed && (cand.appName || "System") === appKey) leader = cand;
                }
            }
            notification.tracked = !AppState.dnd && leader === null;

            var newNotif = {
                "appName": notification.appName || "System",
                "summary": notification.summary || "",
                "body": notification.body || "",
                "icon": notification.appIcon || "",
                "image": notification.tracked ? (notification.image || "") : "",
                "uid": root.nextUid,
                "urgency": notification.urgency !== undefined ? notification.urgency : 1,
                "time": new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
            };

            var uid = root.nextUid++;
            historyModel.insert(0, newNotif);
            notification.closed.connect(function() { root.clearHistoryImage(uid); });

            if (historyModel.count > 50) {
                historyModel.remove(50);
            }

            saveHistoryTimer.restart();

            if (AppState.dnd) {
                AppState.hasUnreadDndNotifs = true;
            }

            var g = Object.assign({}, root.groups);
            if (leader) {
                var prev = g[appKey] || { count: 1 };
                g[appKey] = { count: prev.count + 1, summary: newNotif.summary, body: newNotif.body };
                root.groups = g;
                root.groupTick++;
                return;
            }
            if (notification.tracked) {
                g[appKey] = { count: 1, summary: newNotif.summary, body: newNotif.body };
                root.groups = g;
                root.groupTick++;
                notification.closed.connect(function() {
                    var h = Object.assign({}, root.groups);
                    delete h[appKey];
                    root.groups = h;
                    root.groupTick++;
                });
            }

            if (notification.tracked) {
                var cleanQueue = [];
                for (var i = 0; i < root.activeNotificationQueue.length; i++) {
                    var item = root.activeNotificationQueue[i];
                    if (item && item.tracked && !item.isBeingDismissed) {
                        cleanQueue.push(item);
                    }
                }
                root.activeNotificationQueue = cleanQueue;

                root.activeNotificationQueue.push(notification);

                while (root.activeNotificationQueue.length > 4) {
                    var oldest = root.activeNotificationQueue.shift();
                    if (oldest) {
                        oldest.isBeingDismissed = true;
                        if (typeof oldest.dismiss === "function") {
                            oldest.dismiss();
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: window
        focusable: false

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            right: true
            bottom: true
        }

        implicitWidth: 380
        color: "transparent"
        exclusionMode: ExclusionMode.Normal

        mask: Region {
            item: notifList.count > 0 && notifList.visible ? notifList : null
        }

        ListView {
            id: notifList
            visible: !AppState.notificationsOpen
            width: 360
            height: contentHeight
            spacing: Theme.spMd
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Theme.spMd
            anchors.rightMargin: Theme.spMd

            model: notifServer.trackedNotifications
            interactive: false
            clip: false

            // Toast transitions
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "x"; from: 80; duration: Theme.durMed; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "scale"; from: 0.92; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.12 }
                }
            }

            remove: Transition {
                SequentialAnimation {
                    ParallelAnimation {
                        NumberAnimation { property: "x"; to: 80; duration: Theme.durFast; easing.type: Easing.InCubic }
                        NumberAnimation { property: "opacity"; to: 0.0; duration: Theme.durFast; easing.type: Easing.InCubic }
                        NumberAnimation { property: "scale"; to: 0.92; duration: Theme.durFast; easing.type: Easing.InCubic }
                    }
                    NumberAnimation { property: "height"; to: 0; duration: Theme.durFast; easing.type: Easing.OutCubic }
                }
            }

            displaced: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "y"; duration: Theme.durSlow; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "x"; to: 0; duration: Theme.durMed; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; to: 1.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "scale"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
                }
            }

            delegate: Item {
                id: notifWrapper
                width: 360
                height: Math.max(84, contentLayout.implicitHeight + 28) + stackDepth * 6

                property real progressValue: 1.0

                // Group
                readonly property string appKey: modelData.appName || "System"
                readonly property var grp: { root.groupTick; return root.groups[appKey]; }
                readonly property int count: grp ? grp.count : 1
                readonly property bool grouped: count > 1
                readonly property int stackDepth: Math.min(2, count - 1)
                onCountChanged: if (count > 1) { progressAnim.restart(); countBump.restart(); }

                // Deck
                Repeater {
                    model: notifWrapper.stackDepth
                    delegate: Rectangle {
                        required property int index
                        x: 6 * (index + 1)
                        width: notifCard.width - 12 * (index + 1)
                        y: notifCard.height - 20 + 6 * (index + 1)
                        height: 20
                        z: -0.5 - index * 0.1
                        radius: notifCard.radius
                        color: index === 0 ? Theme.base : Theme.container
                        border.color: Theme.line
                        border.width: 1.5
                    }
                }

                KeycapShadow {
                    target: notifCard
                    offset: 4
                    radius: notifCard.radius
                    z: -1
                }

                Rectangle {
                    id: notifCard
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: parent.height - notifWrapper.stackDepth * 6
                    Behavior on height { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
                    radius: Theme.rCard
                    clip: true
                    color: Theme.base
                    border.color: Theme.line
                    border.width: modelData.urgency === 2 ? 2.5 : 1.5

                    property bool isHovered: cardMouseArea.containsMouse
                    property bool isPressed: cardMouseArea.pressed

                    transform: Translate {
                        x: notifCard.isPressed ? 3 : (notifCard.isHovered ? -2 : 0)
                        y: notifCard.isPressed ? 3 : (notifCard.isHovered ? -2 : 0)

                        Behavior on x { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }
                    }

                    Behavior on border.width { NumberAnimation { duration: Theme.durInstant } }

                    RowLayout {
                        id: contentLayout
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 12
                        }
                        spacing: Theme.spMd

                        // Icon
                        Rectangle {
                            id: iconContainer
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 38
                            Layout.alignment: Qt.AlignTop

                            radius: Theme.rCard
                            color: Theme.container
                            border.color: Theme.line
                            border.width: 1.2

                            Image {
                                id: appImg
                                anchors.fill: parent
                                anchors.margins: 2
                                source: modelData.image !== "" ? modelData.image : ""
                                fillMode: Image.PreserveAspectFit
                                visible: Theme.software
                            }

                            Rectangle {
                                id: appImgMask
                                anchors.fill: appImg
                                radius: Theme.rCard
                                visible: false
                            }

                            OpacityMask {
                                anchors.fill: appImg
                                source: appImg
                                maskSource: appImgMask
                                visible: !Theme.software && modelData.image !== ""
                                z: 1
                            }

                            IconImage {
                                anchors.fill: parent
                                anchors.margins: Theme.spSm
                                source: root.iconSource((modelData.appIcon !== undefined && modelData.appIcon !== "") ? modelData.appIcon : modelData.icon)
                                visible: modelData.image === "" && source != ""
                                z: 2
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰂚"
                                font.family: Theme.font
                                font.pixelSize: 22
                                color: Theme.ink
                                visible: modelData.image === "" &&
                                         root.iconSource((modelData.appIcon !== undefined && modelData.appIcon !== "") ? modelData.appIcon : modelData.icon) === ""
                                z: 2
                            }
                        }

                        // Body
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spXs

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    Layout.fillWidth: true
                                    text: (modelData.appName || "System").toUpperCase()
                                    font.family: Theme.fontMedium; font.weight: Font.Medium
                                    font.pixelSize: Theme.fsCaption
                                    font.letterSpacing: 0.5
                                    color: Theme.ink
                                    opacity: Theme.muted
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    id: countChip
                                    visible: notifWrapper.grouped
                                    Layout.preferredHeight: 18
                                    Layout.preferredWidth: countTxt.implicitWidth + 12
                                    radius: Theme.rChip
                                    color: Theme.peach
                                    border.color: Theme.line
                                    border.width: 1.2

                                    Text {
                                        id: countTxt
                                        anchors.centerIn: parent
                                        text: notifWrapper.count + " new"
                                        font.family: Theme.fontBold; font.weight: Font.Bold
                                        font.pixelSize: Theme.fsCaption
                                        color: Theme.textOn(countChip.color)
                                    }

                                    SequentialAnimation {
                                        id: countBump
                                        NumberAnimation { target: countChip; property: "scale"; to: 1.18; duration: Theme.durInstant; easing.type: Easing.OutCubic }
                                        NumberAnimation { target: countChip; property: "scale"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutBack }
                                    }
                                }

                                KeycapButton {
                                    id: closePopupBtn
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    radius: 4
                                    icon: ""
                                    iconSize: 9
                                    color: Theme.base
                                    hoverColor: Theme.rose
                                    onClicked: {
                                        if (modelData && typeof modelData.dismiss === "function") {
                                            modelData.dismiss();
                                        }
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: notifWrapper.grouped ? notifWrapper.grp.summary : modelData.summary
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsTitle
                                color: Theme.ink
                                wrapMode: Text.Wrap
                            }

                            Text {
                                Layout.fillWidth: true
                                text: notifWrapper.grouped ? notifWrapper.grp.body : modelData.body
                                maximumLineCount: notifWrapper.grouped ? 2 : 4
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: Theme.fsSmall
                                color: Theme.ink
                                opacity: 0.7
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                            }

                            RowLayout {
                                id: actionsLayout
                                Layout.fillWidth: true
                                spacing: Theme.spSm
                                visible: {
                                    if (!modelData.actions || modelData.actions.length === 0) return false;
                                    for (var i = 0; i < modelData.actions.length; i++) {
                                        if (modelData.actions[i].identifier !== "default") return true;
                                    }
                                    return false;
                                }

                                Repeater {
                                    model: modelData.actions

                                    delegate: Button {
                                        id: actionBtn
                                        visible: model.modelData.identifier !== "default"
                                        Layout.preferredHeight: 28
                                        Layout.fillWidth: true
                                        padding: 0

                                        contentItem: Text {
                                            text: model.modelData.text
                                            font.family: Theme.fontBold; font.weight: Font.Bold
                                            font.pixelSize: Theme.fsBody
                                            color: Theme.ink
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }

                                        background: Item {
                                            KeycapShadow {
                                                offset: 2
                                                radius: Theme.rCard
                                            }

                                            Rectangle {
                                                id: actionBtnPlate
                                                anchors.fill: parent
                                                radius: Theme.rCard
                                                color: actionBtn.hovered ? Theme.mint : Theme.base
                                                border.color: Theme.line
                                                border.width: 1.5

                                                transform: Translate {
                                                    x: actionBtn.pressed ? 2 : (actionBtn.hovered ? -1 : 0)
                                                    y: actionBtn.pressed ? 2 : (actionBtn.hovered ? -1 : 0)
                                                    Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                                                    Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                                                }
                                            }
                                        }

                                        onClicked: {
                                            model.modelData.invoke();
                                            if (modelData && typeof modelData.dismiss === "function") {
                                                modelData.dismiss();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouseArea
                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
                        onPressed: (mouse) => { mouse.accepted = true; }
                        onReleased: (mouse) => { mouse.accepted = true; }
                        onClicked: (mouse) => {
                            mouse.accepted = true;
                            if (modelData) {
                                var hasDefault = false;
                                if (modelData.actions) {
                                    for (var i = 0; i < modelData.actions.length; i++) {
                                        if (modelData.actions[i].identifier === "default") {
                                            modelData.actions[i].invoke();
                                            hasDefault = true;
                                            break;
                                        }
                                    }
                                }
                                if (typeof modelData.dismiss === "function") {
                                    modelData.dismiss();
                                }
                            }
                        }
                    }

                    Item {
                        id: progressBarContainer
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        height: 3
                        width: parent.width * notifWrapper.progressValue
                        clip: true
                        visible: modelData.urgency !== 2

                        Rectangle {
                            id: progressBarShape
                            width: notifCard.width
                            height: notifCard.radius * 2
                            radius: notifCard.radius
                            color: Theme.ink
                            opacity: 0.6
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                        }
                    }

                    PropertyAnimation {
                        id: progressAnim
                        target: notifWrapper
                        property: "progressValue"
                        from: 1.0
                        to: 0.0
                        duration: Settings.notifTimeout * 1000
                        running: modelData.urgency !== 2
                        paused: cardMouseArea.containsMouse
                        onFinished: {
                            if (modelData && typeof modelData.dismiss === "function") {
                                modelData.dismiss();
                            }
                        }
                    }
                }
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.isReady
        onActivated: {
            root.closeSidebar();
        }
    }

    PanelWindow {
        id: sidebarWindow
        focusable: AppState.notificationsOpen && root.isReady
        visible: true
        implicitWidth: 460

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: (AppState.notificationsOpen && root.isReady) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            right: true
        }

        color: "transparent"

        Region {
            id: emptyMask
        }

        mask: motion.shown ? shownMask : emptyMask

        Region {
            id: shownMask
            y: 54
            width: sidebarWindow.width
            height: Math.max(0, sidebarWindow.height - 54)
        }

        // Outside click
        HyprlandFocusGrab {
            windows: AppState.barWindow ? [ sidebarWindow, AppState.barWindow ] : [ sidebarWindow ]
            active: root.isReady
            onCleared: root.closeSidebar()
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.isReady
            onClicked: root.closeSidebar()

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                opacity: 0.0
                visible: false

                Behavior on opacity {
                    NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic }
                }
            }
        }

        Item {
            id: contentArea
            anchors.top: parent.top
            anchors.topMargin: 54
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right

            Item {
                id: sidebar
                width: 320

                readonly property real maxHeight: contentArea.height - 24
                readonly property int fitRows: Math.max(1, Math.floor((maxHeight - 80) / historyList.rowH))
                readonly property real wantHeight: historyModel.count > 0 ? 80 + Math.min(historyModel.count, fitRows) * historyList.rowH : 290
                height: Math.round(Math.max(290, Math.min(maxHeight, wantHeight)))
                Behavior on height { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
                anchors.right: parent.right
                anchors.rightMargin: Theme.spXl
                anchors.top: parent.top
                anchors.topMargin: Theme.spMd

                MouseArea {
                    anchors.fill: parent
                    onClicked: (mouse) => { mouse.accepted = true; }
                }

                Item {
                    id: notifCenterWidget
                    anchors.fill: parent

                    // Motion
                    visible: motion.drawn
                    opacity: motion.opacityValue
                    scale: motion.scaleValue
                    transformOrigin: Item.Right
                    transform: Translate { x: motion.offsetValue }

                    KeycapShadow {
                        target: sidebarBody
                        offset: 4
                        radius: sidebarBody.radius
                        z: -1
                    }

                    // Sidebar body
                    Rectangle {
                        id: sidebarBody
                        anchors.fill: parent
                        radius: Theme.rCard
                        border.color: Theme.lineOuter
                        border.width: 2.0
                        color: Theme.panel
                        clip: true
                        focus: true

                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Escape) {
                                root.closeSidebar();
                                event.accepted = true;
                            }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.spLg
                            spacing: Theme.spMd

                            // Header
                            RowLayout {
                                id: widgetHeader
                                Layout.fillWidth: true
                                spacing: Theme.spSm

                                Item {
                                    width: 22
                                    height: 22
                                    Layout.alignment: Qt.AlignVCenter

                                    KeycapShadow {
                                        offset: 1.2
                                        radius: Theme.rChip
                                    }

                                    Rectangle {
                                        id: fill7
                                        anchors.fill: parent
                                        radius: Theme.rChip
                                        color: Theme.rose
                                        border.color: Theme.line
                                        border.width: 1.2

                                        Text {
                                            anchors.centerIn: parent
                                            text: ""
                                            font.family: Theme.font
                                            font.pixelSize: 11
                                            color: Theme.textOn(fill7.color)
                                        }
                                    }
                                }

                                Text {
                                    text: "Notifications"
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsTitle
                                    color: Theme.ink
                                }

                                Item {
                                    visible: historyModel.count > 0
                                    width: countText.implicitWidth + 12
                                    height: 18
                                    Layout.alignment: Qt.AlignVCenter

                                    KeycapShadow {
                                        offset: 1.2
                                        radius: Theme.rChip
                                    }

                                    Rectangle {
                                        id: fill8
                                        anchors.fill: parent
                                        radius: Theme.rChip
                                        color: Theme.rose
                                        border.color: Theme.line
                                        border.width: 1.2

                                        Text {
                                            id: countText
                                            anchors.centerIn: parent
                                            text: historyModel.count.toString()
                                            font.family: Theme.fontBold; font.weight: Font.Bold
                                            font.pixelSize: Theme.fsCaption
                                            color: Theme.textOn(fill8.color)
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                KeycapButton {
                                    id: clearBtn
                                    width: 64
                                    height: 22
                                    radius: Theme.rChip
                                    shadowOffset: 1.5
                                    icon: "󰆴"
                                    text: "Clear"
                                    iconSize: 10
                                    textSize: Theme.fsCaption
                                    color: Theme.base
                                    hoverColor: Theme.rose
                                    visible: historyModel.count > 0
                                    onClicked: {
                                        if (historyModel.count > 0) {
                                            root.clearHistory();
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1.5
                                color: Theme.line
                                opacity: Theme.isDark ? 0.9 : 0.2
                            }

                            // History
                            HistoryList {
                                id: historyList
                                panel: root
                                historyModel: historyModel
                                saveHistoryTimer: saveHistoryTimer
                            }

                            EmptyState {
                                id: emptyStateContainer
                                panel: root
                                historyModel: historyModel
                            }
                        }

                    }
                }
            }
        }
    }
}
