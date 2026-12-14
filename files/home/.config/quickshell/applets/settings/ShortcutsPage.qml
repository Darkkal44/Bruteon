import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../components"
import "../../services"

// Root
ColumnLayout {
    id: page

    // State
    property bool shown: false
    property var binds: []
    property int editLine: -1
    property string error: ""
    readonly property bool capturing: editLine >= 0
    readonly property var modOrder: ["SUPER", "SHIFT", "CTRL", "ALT"]
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/binds.py"

    spacing: 0
    onShownChanged: { editLine = -1; if (shown) load(); }

    function load() {
        listProc.running = true;
    }

    function edit(line) {
        error = "";
        editLine = line;
    }

    function save(line, keys) {
        setProc.command = ["python3", script, "set", String(line), keys];
        setProc.running = true;
    }

    // Labels
    function pretty(k) {
        var map = {
            "SUPER": "Super", "SHIFT": "Shift", "CTRL": "Ctrl", "CONTROL": "Ctrl", "ALT": "Alt",
            "Return": "Enter", "left": "←", "right": "→", "up": "↑", "down": "↓",
            "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic mute",
            "XF86MonBrightnessUp": "Bright +", "XF86MonBrightnessDown": "Bright −",
            "XF86AudioPlay": "Play", "XF86AudioNext": "Next", "XF86AudioPrev": "Prev",
            "mouse:272": "LMB", "mouse:273": "RMB", "Caps_Lock": "Caps", "Num_Lock": "Num",
            "space": "Space", "BackSpace": "Bksp", "Print": "PrtSc"
        };
        return map[k] !== undefined ? map[k] : k;
    }

    function split(keys) {
        return keys.split("+").map(s => s.trim()).filter(s => s !== "");
    }

    function keyName(e) {
        var k = e.key;
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k);
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k);
        if (k >= Qt.Key_F1 && k <= Qt.Key_F24) return "F" + (k - Qt.Key_F1 + 1);
        var map = {};
        map[Qt.Key_Left] = "left"; map[Qt.Key_Right] = "right"; map[Qt.Key_Up] = "up"; map[Qt.Key_Down] = "down";
        map[Qt.Key_Return] = "Return"; map[Qt.Key_Enter] = "Return"; map[Qt.Key_Tab] = "Tab"; map[Qt.Key_Backtab] = "Tab";
        map[Qt.Key_Space] = "space"; map[Qt.Key_Backspace] = "BackSpace"; map[Qt.Key_Delete] = "Delete";
        map[Qt.Key_Insert] = "Insert"; map[Qt.Key_Home] = "Home"; map[Qt.Key_End] = "End";
        map[Qt.Key_PageUp] = "Prior"; map[Qt.Key_PageDown] = "Next"; map[Qt.Key_Print] = "Print";
        map[Qt.Key_Comma] = "comma"; map[Qt.Key_Period] = "period"; map[Qt.Key_Slash] = "slash";
        map[Qt.Key_Minus] = "minus"; map[Qt.Key_Equal] = "equal"; map[Qt.Key_Semicolon] = "semicolon";
        map[Qt.Key_Apostrophe] = "apostrophe"; map[Qt.Key_QuoteLeft] = "grave"; map[Qt.Key_Backslash] = "backslash";
        map[Qt.Key_BracketLeft] = "bracketleft"; map[Qt.Key_BracketRight] = "bracketright";
        map[Qt.Key_VolumeUp] = "XF86AudioRaiseVolume"; map[Qt.Key_VolumeDown] = "XF86AudioLowerVolume";
        map[Qt.Key_VolumeMute] = "XF86AudioMute"; map[Qt.Key_MicMute] = "XF86AudioMicMute"; map[Qt.Key_MonBrightnessUp] = "XF86MonBrightnessUp";
        map[Qt.Key_MonBrightnessDown] = "XF86MonBrightnessDown"; map[Qt.Key_MediaPlay] = "XF86AudioPlay";
        map[Qt.Key_MediaTogglePlayPause] = "XF86AudioPlay"; map[Qt.Key_MediaNext] = "XF86AudioNext";
        map[Qt.Key_MediaPrevious] = "XF86AudioPrev";
        return map[k] || "";
    }

    // Processes
    Process {
        id: listProc
        command: ["python3", page.script]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.binds = JSON.parse(this.text); } catch (e) { page.binds = []; }
            }
        }
    }

    Process {
        id: setProc
        stdout: StdioCollector {
            onStreamFinished: {
                var r = {};
                try { r = JSON.parse(this.text); } catch (e) { r = { ok: false, error: "Could not save" }; }
                if (r.ok) {
                    page.editLine = -1;
                    page.load();
                } else {
                    page.error = r.error || "Could not save";
                }
            }
        }
    }

    Text {
        text: "Click a shortcut to change it. Saved to hyprland.lua."
        font.family: Theme.font; font.pixelSize: Theme.fsCaption
        color: Theme.ink; opacity: 0.5
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.spSm
    }

    Repeater {
        model: page.binds
        delegate: ColumnLayout {
            id: entry
            required property var modelData
            required property int index
            readonly property bool editing: page.editLine === modelData.line && !modelData.fixed
            readonly property bool newSection: index === 0 || page.binds[index - 1].section !== modelData.section
            Layout.fillWidth: true
            spacing: 0

            Text {
                visible: entry.newSection
                text: entry.modelData.section.toUpperCase()
                font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsCaption
                color: Theme.ink; opacity: 0.5
                Layout.topMargin: entry.index === 0 ? 0 : Theme.spLg
                Layout.bottomMargin: 2
            }

            SettingRow {
                title: entry.modelData.label
                desc: entry.editing ? (page.error !== "" ? page.error : "Press a key, Esc to cancel") : ""
                dimmed: page.capturing && !entry.editing

                Loader {
                    sourceComponent: entry.editing ? editor : viewer
                }

                // View
                Component {
                    id: viewer
                    Row {
                        spacing: 5
                        Repeater {
                            model: page.split(entry.modelData.keys)
                            delegate: KeyChip {
                                required property var modelData
                                text: page.pretty(modelData)
                                clickable: !entry.modelData.fixed && !page.capturing
                                dashed: entry.modelData.fixed
                                onClicked: page.edit(entry.modelData.line)
                            }
                        }
                    }
                }

                // Edit
                Component {
                    id: editor
                    Row {
                        id: ed
                        spacing: 5
                        focus: true
                        property var mods: page.split(entry.modelData.keys).filter(k => page.modOrder.indexOf(k.toUpperCase()) >= 0).map(k => k.toUpperCase())
                        property string key: {
                            var parts = page.split(entry.modelData.keys).filter(k => page.modOrder.indexOf(k.toUpperCase()) < 0);
                            return parts.length ? parts[parts.length - 1] : "";
                        }
                        readonly property string combo: page.modOrder.filter(m => mods.indexOf(m) >= 0).concat(key !== "" ? [key] : []).join(" + ")
                        Component.onCompleted: forceActiveFocus()

                        function toggle(m) {
                            page.error = "";
                            mods = mods.indexOf(m) >= 0 ? mods.filter(x => x !== m) : mods.concat([m]);
                        }

                        Keys.onPressed: (e) => {
                            e.accepted = true;
                            if (e.key === Qt.Key_Escape) { page.editLine = -1; return; }
                            var name = page.keyName(e);
                            if (name === "") return;
                            var m = mods.filter(x => x === "SUPER");
                            if (e.modifiers & Qt.ShiftModifier) m.push("SHIFT");
                            if (e.modifiers & Qt.ControlModifier) m.push("CTRL");
                            if (e.modifiers & Qt.AltModifier) m.push("ALT");
                            if (m.length > 1 || (m.length === 1 && m[0] !== "SUPER")) mods = m;
                            page.error = "";
                            key = name;
                        }

                        Repeater {
                            model: page.modOrder
                            delegate: KeyChip {
                                required property var modelData
                                text: page.pretty(modelData)
                                clickable: true
                                active: ed.mods.indexOf(modelData) >= 0
                                onClicked: ed.toggle(modelData)
                            }
                        }

                        KeyChip {
                            width: Math.max(implicitWidth, 54)
                            text: ed.key !== "" ? page.pretty(ed.key) : "…"
                            active: true
                            activeColor: Theme.lavender
                        }

                        Item { width: 4; height: 1 }

                        KeycapButton {
                            width: 24; height: 24
                            radius: Theme.rChip
                            icon: "󰄬"
                            iconSize: 12
                            color: Theme.mint
                            opacity: ed.key !== "" ? 1 : 0.4
                            onClicked: if (ed.key !== "") page.save(entry.modelData.line, ed.combo)
                        }

                        KeycapButton {
                            width: 24; height: 24
                            radius: Theme.rChip
                            icon: "󰅖"
                            iconSize: 12
                            hoverColor: Theme.rose
                            onClicked: page.editLine = -1
                        }
                    }
                }
            }
        }
    }
}
