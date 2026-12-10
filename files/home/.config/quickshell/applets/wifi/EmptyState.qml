import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
ColumnLayout {
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
    spacing: Theme.spLg
    visible: !panel.wifiEnabled

    // Config
    required property var panel

    EmptyHint {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 40
        icon: "󰤮"
        title: "Wi-Fi is off"
        body: "Turn it on to see networks around you."
        actionText: "Turn on"
        actionIcon: "󰖩"
        onAction: panel.toggleWifi(true)
    }
}
