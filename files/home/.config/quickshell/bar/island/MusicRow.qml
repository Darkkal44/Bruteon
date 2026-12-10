import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
RowLayout {
    id: musicRow
    anchors.left: parent.left
    anchors.leftMargin: 52
    y: 0
    width: host.leftContentWidth
    height: parent.height
    spacing: 0
    opacity: (host.smoothMusicActive && host.displayedHudOwner === "music") ? host.hudContentOpacity * host.compactOpacity : 0.0
    scale: host.hudContentScale * (0.94 + 0.06 * host.compactOpacity)
    visible: opacity > 0.0
    transform: Translate { y: host.hudContentY }

    // Config
    required property var host


    // Track info
    ColumnLayout {
        id: musicTitleContainer
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 1
        clip: true

        property string currentTitle: host.cleanMusicTitle
        property string currentArtist: host.cleanMusicArtist

        onCurrentTitleChanged: {
            if (musicTitleText.text !== currentTitle) {
                musicGhostText.text = musicTitleText.text;
                musicTitleText.text = currentTitle;
                musicGhostArtist.text = musicArtistText.text;
                musicArtistText.text = currentArtist;
                musicTitleSlideAnim.restart();
            }
        }

        onCurrentArtistChanged: {
            if (musicArtistText.text !== currentArtist) {
                musicArtistText.text = currentArtist;
            }
        }

        Component.onCompleted: {
            musicTitleText.text = currentTitle;
            musicArtistText.text = currentArtist;
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: musicTitleText.implicitHeight

            Text {
                id: musicGhostText
                width: parent.width
                text: ""
                font.family: Theme.fontMedium
                font.bold: true
                font.pixelSize: Theme.fsBody
                color: Theme.ink
                opacity: 0.0
            }

            Text {
                id: musicTitleText
                width: parent.width
                text: musicTitleContainer.currentTitle
                font.family: Theme.fontMedium
                font.bold: true
                font.pixelSize: Theme.fsBody
                color: Theme.ink
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: musicArtistText.implicitHeight
            visible: musicTitleContainer.currentArtist !== ""

            Text {
                id: musicGhostArtist
                width: parent.width
                text: ""
                font.family: Theme.font
                font.pixelSize: Theme.fsSmall
                font.bold: true
                color: Theme.ink
                opacity: 0.0
            }

            Text {
                id: musicArtistText
                width: parent.width
                text: musicTitleContainer.currentArtist
                font.family: Theme.font
                font.pixelSize: Theme.fsSmall
                font.bold: false
                color: Theme.ink
                opacity: 0.72
            }
        }

        // Track animation
        ParallelAnimation {
            id: musicTitleSlideAnim
            running: false

            NumberAnimation {
                target: musicGhostText; property: "opacity"
                from: 1.0; to: 0.0; duration: Theme.durMed; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: musicGhostText; property: "x"
                from: 0; to: -10; duration: Theme.durMed; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: musicGhostArtist; property: "opacity"
                from: 0.65; to: 0.0; duration: Theme.durMed; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: musicGhostArtist; property: "x"
                from: 0; to: -10; duration: Theme.durMed; easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: musicTitleText; property: "opacity"
                from: 0.0; to: 1.0; duration: Theme.durSlow; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: musicTitleText; property: "x"
                from: 12; to: 0; duration: Theme.durSlow; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: musicArtistText; property: "opacity"
                from: 0.0; to: 0.65; duration: Theme.durSlow; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: musicArtistText; property: "x"
                from: 12; to: 0; duration: Theme.durSlow; easing.type: Easing.OutCubic
            }
        }
    }
}
