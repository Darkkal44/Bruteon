pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Software renderer
    readonly property bool software: Quickshell.env("QT_QUICK_BACKEND") === "software"

    // Loader
    readonly property FileView _file: FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/data/colors.json"
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property string surface: "#19120c"
            property string surface_container: "#261e18"
            property string surface_variant: "#51443b"
            property string primary: "#ffb77a"
            property string primary_container: "#6b3b05"
            property string on_primary_container: "#ffdcc1"
            property string on_surface: "#efe0d6"
            property string on_surface_variant: "#d6c3b6"
            property string outline: "#9e8e82"
            property string outline_variant: "#51443b"
            property string base: "#efe0d6"
            property string container: "#d6c3b6"
            property string ink: "#19120c"
            property string peach: "#ffb77a"
            property string rose: "#ffb4ab"
            property string mint: "#c3cb97"
            property string lavender: "#e3c0a5"
            property string yellow: "#5a422e"
        }
    }

    // Mode
    readonly property bool dark: Settings.dark
    property real t: dark ? 1 : 0
    Behavior on t { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
    readonly property bool isDark: t > 0.5

    function mix(a, b, k) {
        var x = Qt.color(a), y = Qt.color(b);
        return Qt.rgba(x.r + (y.r - x.r) * k, x.g + (y.g - x.g) * k, x.b + (y.b - x.b) * k, 1);
    }

    function lum(c) {
        var x = Qt.color(c);
        return 0.2126 * x.r + 0.7152 * x.g + 0.0722 * x.b;
    }

    function textOn(c) {
        if (Qt.color(c).a < 0.5) return ink;
        return lum(c) > 0.42 ? adapter.ink : adapter.on_surface;
    }

    function pop(c) {
        var x = Qt.color(c);
        return Qt.hsla(x.hslHue, Math.min(0.85, x.hslSaturation * 1.15 + 0.05), Math.min(0.78, Math.max(0.68, x.hslLightness)), 1);
    }

    // Charcoal
    function tone(c, k, l) {
        var x = Qt.color(c);
        return Qt.hsla(Math.max(0, x.hslHue), x.hslSaturation * k, l === undefined ? x.hslLightness : l, 1);
    }

    // Tint
    readonly property real tintHue: Math.max(0, Qt.color(adapter.primary).hslHue)
    function tint(l, sat) { return Qt.hsla(tintHue, sat, l, 1); }
    function tintOf(c, sat) { return tint(Qt.color(c).hslLightness, sat); }

    // Raw
    readonly property color surface: mix(adapter.surface, tintOf(adapter.surface, 0.22), t)
    readonly property color surface_container: mix(adapter.surface_container, tintOf(adapter.surface_container, 0.22), t)
    readonly property color surface_variant: mix(adapter.surface_variant, tintOf(adapter.surface_variant, 0.2), t)
    readonly property color primary: adapter.primary
    readonly property color primary_container: adapter.primary_container
    readonly property color on_primary_container: adapter.on_primary_container
    readonly property color on_surface: adapter.on_surface
    readonly property color on_surface_variant: adapter.on_surface_variant
    readonly property color outline: mix(adapter.outline, tintOf(adapter.outline, 0.15), t)
    readonly property color outline_variant: mix(adapter.outline_variant, tintOf(adapter.outline_variant, 0.2), t)

    // Dark
    readonly property color dCard: tint(0.145, 0.22)
    readonly property color dWell: tint(0.075, 0.22)
    readonly property color dPanel: tint(0.07, 0.22)
    readonly property color dEdge: "#04060a"
    readonly property color dDrop: "#050403"

    // Preview
    readonly property color lightBase: adapter.base
    readonly property color lightInk: adapter.ink
    readonly property color darkBase: dCard
    readonly property color darkInk: adapter.on_surface
    readonly property color darkEdge: dEdge

    // Flip
    readonly property color base: mix(adapter.base, dCard, t)
    readonly property color container: mix(adapter.container, dWell, t)
    readonly property color panel: mix(adapter.base, dPanel, t)
    readonly property color well: mix(adapter.base, dPanel, t)
    readonly property color ink: mix(adapter.ink, adapter.on_surface, t)
    readonly property color line: mix(adapter.ink, dEdge, t)
    readonly property color lineOuter: mix(adapter.ink, "#04060a", t)
    readonly property color shadow: mix(adapter.ink, dDrop, t)
    readonly property color onAccent: adapter.ink
    readonly property real shadowScale: Settings.shadowDepth

    // Accents
    readonly property color peach: mix(adapter.peach, pop(adapter.peach), t)
    readonly property color rose: mix(adapter.rose, pop(adapter.rose), t)
    readonly property color mint: mix(adapter.mint, pop(adapter.mint), t)
    readonly property color lavender: mix(adapter.lavender, pop(adapter.lavender), t)
    readonly property color yellow: adapter.yellow

    // Fonts
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string fontMedium: "JetBrainsMono Nerd Font Medium"
    readonly property string fontDemi: "JetBrainsMono Nerd Font DemiBold"
    readonly property string fontBold: "JetBrainsMono Nerd Font Bold"

    // Type
    readonly property int fsCaption: 9
    readonly property int fsSmall: 10
    readonly property int fsBody: 11
    readonly property int fsTitle: 13
    readonly property int fsHeading: 16
    readonly property real muted: 0.6
    readonly property real faint: 0.42

    // Space
    readonly property int spXs: 4
    readonly property int spSm: 8
    readonly property int spMd: 12
    readonly property int spLg: 16
    readonly property int spXl: 20
    readonly property int spXxl: 24

    // Radius
    readonly property int rChip: 6
    readonly property int rCard: 10
    readonly property int rPanel: 14

    // Motion
    readonly property int durInstant: 90
    readonly property int durFast: 140
    readonly property int durMed: 200
    readonly property int durSlow: 280
    readonly property int stagger: 22

    // Helpers
    function withAlpha(c, a) {
        var col = Qt.color(c);
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    // Fallbacks
    readonly property color coral: peach
    readonly property color purple: lavender
    readonly property color cream: container
}
