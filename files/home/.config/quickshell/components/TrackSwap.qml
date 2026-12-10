import QtQuick
import qs.services

// Root
Item {
    id: swap
    visible: false
    width: 0
    height: 0

    // Config
    property var media: null
    property bool onScreen: true

    // Shown
    property string shownTitle: ""
    property string shownArtist: ""
    property string shownArt: ""

    // Motion
    property real txOpacity: 1.0
    property real txX: 0.0
    property real artOpacity: 1.0
    property real artScale: 1.0
    property real artX: 0.0
    readonly property int dir: (media && Date.now() - media.skipAt < 3000) ? media.skipDir : 1

    function sync() {
        shownTitle = media ? media.cleanTitle : "";
        shownArtist = media ? media.trackArtist : "";
        shownArt = media ? media.artUrl : "";
        shownAlbum = albumNow;
    }

    function reset() {
        txOpacity = 1.0; txX = 0.0; artOpacity = 1.0; artScale = 1.0; artX = 0.0;
    }

    Component.onCompleted: sync()

    Connections {
        target: swap.media
        ignoreUnknownSignals: true

        function onCleanTitleChanged() {
            waitTimer.stop();
            swap.artHold = false;
            if (!swap.onScreen) {
                trackAnim.stop();
                swap.reset();
                swap.sync();
                return;
            }
            swap.staleArt = swap.shownArt;
            trackAnim.restart();
        }

        function onArtUrlChanged() {
            if (swap.artHold) {
                if (swap.media.artUrl !== swap.staleArt || swap.media.artUrl === "") swap.releaseArt();
                return;
            }
            if (trackAnim.running) { swap.artDirty = true; return; }
            if (!swap.onScreen) { swap.shownArt = swap.media.artUrl; return; }
            artAnim.restart();
        }

        function onTrackArtistChanged() {
            if (!trackAnim.running) swap.shownArtist = swap.media.trackArtist;
        }
    }

    property bool artDirty: false
    property bool artHold: false
    property string staleArt: ""
    property string shownAlbum: ""
    readonly property string albumNow: (media && media.activePlayer && media.activePlayer.trackAlbum) ? media.activePlayer.trackAlbum : ""

    // Art wait
    function releaseArt() {
        waitTimer.stop();
        artHold = false;
        shownArt = media ? media.artUrl : "";
        shownAlbum = albumNow;
        artIn.restart();
    }

    Timer {
        id: waitTimer
        interval: 1500
        onTriggered: if (swap.artHold) swap.releaseArt()
    }

    SequentialAnimation {
        id: artIn
        ParallelAnimation {
            NumberAnimation { target: swap; property: "artOpacity"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "artScale"; to: 1.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "artX"; to: 0.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: trackAnim
        onStopped: {
            if (!swap.artHold && swap.media && swap.shownArt !== swap.media.artUrl) {
                swap.artDirty = false;
                if (swap.onScreen) artAnim.restart(); else swap.shownArt = swap.media.artUrl;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: swap; property: "txOpacity"; to: 0.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "txX"; to: -swap.dir * 16; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "artOpacity"; to: 0.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "artScale"; to: 0.9; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "artX"; to: -swap.dir * 10; duration: Theme.durFast; easing.type: Easing.OutCubic }
        }
        ScriptAction {
            script: {
                var art = swap.media ? swap.media.artUrl : "";
                var sameAlbum = swap.albumNow !== "" && swap.albumNow === swap.shownAlbum;
                var stale = art !== "" && art === swap.staleArt && !sameAlbum;
                var keepArt = swap.shownArt;
                swap.sync();
                swap.txX = swap.dir * 16;
                swap.artX = swap.dir * 10;
                if (stale) {
                    swap.shownArt = keepArt;
                    swap.artHold = true;
                    waitTimer.restart();
                } else {
                    swap.shownAlbum = swap.albumNow;
                }
            }
        }
        ParallelAnimation {
            NumberAnimation { target: swap; property: "txOpacity"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
            NumberAnimation { target: swap; property: "txX"; to: 0.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 50 }
                ScriptAction { script: if (!swap.artHold) artIn.restart() }
            }
        }
    }

    SequentialAnimation {
        id: artAnim
        NumberAnimation { target: swap; property: "artOpacity"; to: 0.0; duration: Theme.durInstant; easing.type: Easing.OutCubic }
        ScriptAction { script: swap.shownArt = swap.media ? swap.media.artUrl : "" }
        NumberAnimation { target: swap; property: "artOpacity"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
    }
}
