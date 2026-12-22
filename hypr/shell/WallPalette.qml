import QtQuick

// Picks a palette from the wallpaper (like the app's "From wallpaper"): the picture is shrunk and its
// most common strong colours are kept
Canvas {
    id: c
    width: 48; height: 27; visible: false
    property string src: Walls.path
    property var colors: []
    signal ready(var colors)
    onSrcChanged: loadImage(src)
    Component.onCompleted: loadImage(src)
    onImageLoaded: requestPaint()
    onPaint: {
        if (!isImageLoaded(src)) return;
        const g = getContext("2d"); g.drawImage(src, 0, 0, width, height);
        const d = g.getImageData(0, 0, width, height).data, buckets = {};
        for (let i = 0; i < d.length; i += 4) {
            const r = d[i], gg = d[i + 1], b = d[i + 2], mx = Math.max(r, gg, b), mn = Math.min(r, gg, b);
            const sat = mx ? (mx - mn) / mx : 0; if (mx < 40) continue;
            const k = (r >> 5) + "," + (gg >> 5) + "," + (b >> 5);
            const e = buckets[k] || (buckets[k] = { n: 0, r: 0, g: 0, b: 0, s: 0 });
            e.n++; e.r += r; e.g += gg; e.b += b; e.s += sat;
        }
        const list = Object.values(buckets).sort((a, b) => (b.n * (0.4 + b.s / b.n)) - (a.n * (0.4 + a.s / a.n))).slice(0, 5)
            .map(e => Qt.rgba(e.r / e.n / 255 * 0.75, e.g / e.n / 255 * 0.75, e.b / e.n / 255 * 0.75, 1).toString());
        colors = list; ready(list);
    }
}
