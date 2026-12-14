import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import Quickshell.Networking
import "../services"

// Shared bar state. BarWindow.qml draws one bar per selected monitor.
ShellRoot {
    id: root

    property bool isReady: false

    readonly property real volumeLevel: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Pipewire.defaultAudioSink.audio.volume : 0.0
    readonly property bool volumeMuted: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Pipewire.defaultAudioSink.audio.muted : false
    readonly property real micLevel: PrivacyService.micLevel
    readonly property bool micMuted: PrivacyService.micMuted
    readonly property bool hasMic: PrivacyService.hasMic

    readonly property bool bluetoothEnabled: {
        if (Bluetooth.defaultAdapter) return Bluetooth.defaultAdapter.enabled;
        if (Bluetooth.adapters && typeof Bluetooth.adapters.count === "number") {
            for (var i = 0; i < Bluetooth.adapters.count; i++) {
                var ad = Bluetooth.adapters.get(i);
                if (ad && ad.enabled) return true;
            }
        }
        return false;
    }

    readonly property bool bluetoothConnected: {
        if (!bluetoothEnabled) return false;
        if (!Bluetooth.devices) return false;

        if (typeof Bluetooth.devices.count === "number") {
            for (var i = 0; i < Bluetooth.devices.count; i++) {
                var dev = Bluetooth.devices.get(i);
                if (dev && dev.connected) return true;
            }
        }

        var devices = Object.values(Bluetooth.devices);
        if (devices && devices.length > 0) {
            for (var j = 0; j < devices.length; j++) {
                var d = devices[j];
                if (d && d.connected) return true;
            }
        }

        return false;
    }

    readonly property bool wifiConnected: Networking.connectivity !== NetworkConnectivity.None

    Timer {
        id: readyTimer
        interval: 1500
        running: Pipewire.ready
        repeat: false
        onTriggered: {
            root.isReady = true;
        }
    }

    Component.onCompleted: {
        SystemTray.isService = true;
    }

    // One menu is shared by every bar; it anchors to the item that opened it.
    TrayMenu { id: trayMenu }

    Variants {
        model: Settings.barScreens

        BarWindow {
            required property var modelData
            host: root
            screen: modelData
            trayMenu: trayMenu
        }
    }
}
