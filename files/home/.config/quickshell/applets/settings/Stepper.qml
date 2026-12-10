import QtQuick
import "../../components"
import "../../services"

// Root
Item {
    id: st

    // Config
    property real value: 0
    property real from: 0
    property real to: 10
    property real step: 1
    property int decimals: 0
    property bool signed: false
    property string suffix: ""
    property var format: null
    property int valueWidth: 56
    signal moved(real value)

    implicitWidth: 24 + valueWidth + 24 + 12
    implicitHeight: 24
    width: implicitWidth
    height: implicitHeight

    function nudge(d) {
        var v = Math.round((st.value + d * st.step) / st.step) * st.step;
        v = Math.max(st.from, Math.min(st.to, v));
        if (Math.abs(v - st.value) > 1e-6) st.moved(Number(v.toFixed(3)));
    }

    KeycapButton {
        id: minus
        width: 24; height: 24
        radius: Theme.rChip
        shadowOffset: 1.5
        icon: "󰍴"
        iconSize: 12
        opacity: st.value > st.from ? 1 : 0.4
        onClicked: st.nudge(-1)
    }

    Text {
        anchors.left: minus.right
        anchors.right: plus.left
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: st.format ? st.format(st.value) : (st.signed && st.value > 0 ? "+" : "") + st.value.toFixed(st.decimals) + st.suffix
        font.family: Theme.fontBold; font.weight: Font.Bold
        font.pixelSize: Theme.fsBody
        color: Theme.ink
    }

    KeycapButton {
        id: plus
        width: 24; height: 24
        anchors.right: parent.right
        anchors.rightMargin: 2
        radius: Theme.rChip
        shadowOffset: 1.5
        icon: "󰐕"
        iconSize: 12
        opacity: st.value < st.to ? 1 : 0.4
        onClicked: st.nudge(1)
    }
}
