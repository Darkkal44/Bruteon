import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "./bar"
import "./applets"
import "./services"
import "./components"

ShellRoot {
    id: root

    // Toggles
    Instantiator {
        model: [
            { name: "power", description: "Toggle Power Menu", flag: "powerOpen" },
            { name: "wifi", description: "Toggle Wifi Applet", flag: "wifiOpen" },
            { name: "bluetooth", description: "Toggle Bluetooth Applet", flag: "bluetoothOpen" },
            { name: "search", description: "Toggle App Search", flag: "searchOpen" },
            { name: "wallpaper", description: "Toggle Wallpaper Switcher", flag: "wallpaperOpen" },
            { name: "clipboard", description: "Toggle Clipboard Manager", flag: "clipboardOpen" },
            { name: "dashboard", description: "Toggle Dashboard", flag: "dashboardOpen" },
            { name: "tasks", description: "Toggle Tasks", flag: "tasksOpen" },
            { name: "notifications", description: "Toggle Notifications", flag: "notificationsOpen" },
            { name: "clock", description: "Toggle Calendar Clock", flag: "clockOpen" },
            { name: "nowplaying", description: "Toggle Fullscreen Player", flag: "nowPlayingOpen" },
            { name: "settings", description: "Toggle Settings", flag: "settingsOpen" }
        ]

        delegate: GlobalShortcut {
            required property var modelData
            name: modelData.name
            description: modelData.description
            onPressed: AppState[modelData.flag] = !AppState[modelData.flag]
        }
    }

    // Lock
    GlobalShortcut {
        name: "lock"
        description: "Lock Screen"
        onPressed: AppState.lockOpen = true
    }

    // Switcher
    GlobalShortcut {
        name: "switcher"
        description: "Toggle Window Switcher"
        onPressed: {
            if (!AppState.switcherOpen) {
                AppState.switcherOpen = true;
            } else {
                windowSwitcherApplet.cycleNext();
            }
        }
    }

    // Bar
    Bar { id: bar }
    WallReveal {}

    // Applets
    Lockscreen { id: lockscreenApplet }
    Bluetooth { id: bluetoothApplet }
    Wifi { id: wifiApplet }
    Powermenu { id: powermenuApplet }
    Tasks { id: tasksApplet }
    Notifications { id: notifsApplet }
    Search { id: searchApplet }
    Clipboard { id: clipboardApplet }
    WallpaperSwitcher { id: wallpaperApplet }
    Dashboard { id: dashboardApplet }
    ExpandedClock { id: expandedClockApplet }
    WindowSwitcher { id: windowSwitcherApplet }
    NowPlaying { id: nowPlayingApplet }
    SettingsPanel { id: settingsApplet }
}
