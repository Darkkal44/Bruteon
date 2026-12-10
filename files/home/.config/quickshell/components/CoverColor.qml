import QtQuick
import qs.services

// Cover accent
Item {
    id: cc
    width: 0
    height: 0
    visible: false

    property string source: MediaService.artUrl
    property color fallback: Theme.peach

    property real hue: 0
    property real sat: 0
    readonly property bool has: sat > 0.12
    property color accent: has ? Qt.hsla(hue, Math.min(0.5, sat * 0.6 + 0.12), 0.17, 1) : fallback
    readonly property color hover: accent
    readonly property color iconOn: has ? "#ffffff" : Theme.ink
    Behavior on accent { ColorAnimation { duration: 400 } }

    Canvas {
        id: cv
        width: 16
        height: 16
        property string src: cc.source
        onSrcChanged: { if (src !== "") loadImage(src); else cc.sat = 0; }
        Component.onCompleted: if (src !== "") loadImage(src)
        onImageLoaded: requestPaint()
        onPaint: {
            if (src === "" || !isImageLoaded(src)) return;
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, 16, 16);
            ctx.drawImage(src, 0, 0, 16, 16);
            var d = ctx.getImageData(0, 0, 16, 16).data;
            var sx = 0, sy = 0, ws = 0, wt = 0;
            for (var i = 0; i < d.length; i += 4) {
                var r = d[i] / 255, g = d[i + 1] / 255, b = d[i + 2] / 255;
                var mx = Math.max(r, g, b), mn = Math.min(r, g, b);
                if (mx < 0.12) continue;
                var s = (mx - mn) / mx;
                var w = 0.02 + s * s * s;
                var h = 0;
                if (mx !== mn) {
                    if (mx === r) h = ((g - b) / (mx - mn) + 6) % 6;
                    else if (mx === g) h = (b - r) / (mx - mn) + 2;
                    else h = (r - g) / (mx - mn) + 4;
                    h /= 6;
                }
                sx += Math.cos(h * 6.2832) * w;
                sy += Math.sin(h * 6.2832) * w;
                ws += w * s;
                wt += w;
            }
            if (wt <= 0) { cc.sat = 0; return; }
            var hue = Math.atan2(sy, sx) / 6.2832;
            if (hue < 0) hue += 1;
            cc.hue = hue;
            cc.sat = Math.min(1, ws / wt * 1.6);
        }
    }
}
