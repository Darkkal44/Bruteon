import QtQuick

// Root
Item {
    id: motion

    // Config
    property bool open: false
    property real direction: 1
    property real distance: 44
    property int openMs: 380
    property int closeMs: 260

    // State
    property real progress: 0
    readonly property bool running: anim.running
    readonly property bool shown: open || progress > 0.001
    property bool warming: false
    readonly property bool drawn: shown || warming

    // Derived
    readonly property real opacityValue: warming && !shown ? 0.01 : 1 - Math.pow(1 - progress, 2.2)
    readonly property real scaleValue: 0.965 + 0.035 * progress
    readonly property real offsetValue: direction * distance * (1 - progress)

    // Stagger
    function stage(delay) {
        return Math.max(0, Math.min(1, (progress - delay) / (1 - delay)))
    }

    onOpenChanged: {
        anim.stop()
        var target = open ? 1 : 0
        var span = Math.abs(target - progress)
        if (span < 0.001) {
            progress = target
            return
        }
        anim.to = target
        anim.duration = Math.max(90, (open ? openMs : closeMs) * span)
        anim.easing.bezierCurve = open ? [0.2, 0, 0, 1, 1, 1] : [0.4, 0, 0.6, 1, 1, 1]
        anim.start()
    }

    // Prewarm
    Timer {
        interval: 2500
        running: true
        onTriggered: motion.warming = true
    }

    Timer {
        interval: 2800
        running: true
        onTriggered: motion.warming = false
    }

    NumberAnimation {
        id: anim
        target: motion
        property: "progress"
        easing.type: Easing.BezierSpline
    }
}
