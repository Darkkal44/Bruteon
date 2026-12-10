import QtQuick
import Qt5Compat.GraphicalEffects
import qs.services

// Lyrics
Item {
    id: lv

    property var media: MediaService
    property real fontSize: 15
    property int align: Text.AlignHCenter
    property real lineGap: 8
    readonly property bool synced: LyricsService.synced
    readonly property string st: LyricsService.state

    // Clock
    property real lead: Settings.lyricsLead
    property real nowPos: media.position
    FrameAnimation {
        running: lv.visible && media.isPlaying && LyricsService.synced
        onTriggered: lv.nowPos = media.position + Math.min(0.6, (Date.now() - media.lastTick) / 1000.0)
    }
    Connections {
        target: media
        function onPositionChanged() { if (!media.isPlaying) lv.nowPos = media.position; }
    }

    // Current line
    readonly property int idx: {
        var L = LyricsService.lines;
        var p = lv.nowPos + lv.lead;
        var lo = 0, hi = L.length - 1, r = -1;
        while (lo <= hi) {
            var mid = (lo + hi) >> 1;
            if (L[mid].t <= p) { r = mid; lo = mid + 1; } else hi = mid - 1;
        }
        return r;
    }

    onVisibleChanged: if (visible) list.snap()

    layer.enabled: !Theme.software
    layer.smooth: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: lv.width
            height: lv.height
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#00000000" }
                GradientStop { position: 0.22; color: "#ff000000" }
                GradientStop { position: 0.78; color: "#ff000000" }
                GradientStop { position: 1.0; color: "#00000000" }
            }
        }
    }

    // Synced
    ListView {
        id: list
        anchors.fill: parent
        visible: lv.synced
        model: lv.synced ? LyricsService.lines : []
        interactive: false
        clip: true
        spacing: lv.lineGap
        currentIndex: Math.max(0, lv.idx)
        highlightRangeMode: ListView.StrictlyEnforceRange
        readonly property real curH: lv.fontSize * 1.5
        preferredHighlightBegin: (height - curH) / 2
        preferredHighlightEnd: (height + curH) / 2
        highlightMoveDuration: jumping ? 0 : 420
        highlightMoveVelocity: -1
        property bool jumping: false
        function snap() {
            jumping = true;
            currentIndex = Qt.binding(function() { return Math.max(0, lv.idx); });
            positionViewAtIndex(Math.max(0, lv.idx), ListView.Center);
            jumpTimer.restart();
        }
        Timer { id: jumpTimer; interval: 80; onTriggered: list.jumping = false }
        onCountChanged: snap()
        onModelChanged: snap()
        header: Item { height: 1 }
        footer: Item { height: 1 }

        delegate: Item {
            id: row
            required property var modelData
            required property int index
            width: list.width
            height: lineText.implicitHeight + 2

            readonly property bool cur: index === lv.idx
            readonly property real dist: Math.abs(index - lv.idx)

            Text {
                id: lineText
                width: parent.width
                text: row.modelData.text !== "" ? row.modelData.text : "♪"
                wrapMode: Text.Wrap
                font.family: Theme.fontBold
                font.bold: true
                font.pixelSize: lv.fontSize
                color: Theme.ink
                transformOrigin: lv.align === Text.AlignLeft ? Item.Left : Item.Center
                horizontalAlignment: lv.align
                scale: row.cur ? 1.0 : 0.82
                opacity: row.cur ? 1.0 : Math.max(0.16, 0.5 - row.dist * 0.1)
                Behavior on scale { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: lv.media.setPosition(row.modelData.t)
            }
        }
    }

    // Plain
    Flickable {
        id: plainFlick
        anchors.fill: parent
        visible: !lv.synced && lv.st === "ok"
        contentHeight: plainText.height + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Text {
            id: plainText
            y: 12
            width: parent.width
            text: LyricsService.plain
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fsBody
            lineHeight: 1.25
            horizontalAlignment: Text.AlignHCenter
            color: Theme.ink
            opacity: 0.8
        }
    }

    // Status
    Text {
        anchors.centerIn: parent
        visible: lv.st === "none"
        text: "No lyrics found"
        font.family: Theme.fontMedium; font.weight: Font.Medium
        font.pixelSize: Math.max(12, lv.fontSize * 0.8)
        color: Theme.ink
        opacity: Theme.muted
    }

    // Loading
    Row {
        id: dots
        anchors.centerIn: parent
        spacing: Math.max(6, lv.fontSize * 0.4)
        visible: lv.st === "loading"

        Repeater {
            model: 3
            delegate: Rectangle {
                id: dot
                width: Math.max(7, lv.fontSize * 0.5)
                height: width
                radius: width / 2
                color: Theme.ink
                opacity: 0.25

                SequentialAnimation {
                    running: dots.visible
                    loops: Animation.Infinite
                    PauseAnimation { duration: index * 160 }
                    NumberAnimation { target: dot; property: "opacity"; to: 0.9; duration: Theme.durSlow; easing.type: Easing.InOutSine }
                    NumberAnimation { target: dot; property: "opacity"; to: 0.25; duration: Theme.durSlow; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: (2 - index) * 160 }
                }
            }
        }
    }
}
