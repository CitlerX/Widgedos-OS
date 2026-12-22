pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wallpapers: Orchard photos, the Widgdows glass picture, your own pictures, Wallpaper Engine
Singleton {
    id: w
    readonly property string dir: "/usr/share/widgdows/wallpapers/"
    property var photos: []        // { id, title, path }
    property var mine: []          // pictures in ~/Pictures/Wallpapers
    readonly property string current: Prefs.wallpaper
    readonly property string path: pathOf(current)

    function title(n) { return n.replace(/\.[a-z]+$/i, "").replace(/[-_]/g, " ").replace(/\b\w/g, c => c.toUpperCase()) }
    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }   // a # or % in a name is not part of the address
    function pathOf(id) {
        if (id.startsWith("photo:")) {
            for (const p of photos) if (p.id === id) return url(p.path);
            return photos.length ? url(photos[0].path) : "file://" + dir + "widgdows-glass-3840x2160.png";
        }
        if (id.startsWith("file:")) return url(id.slice(5));
        return "file://" + dir + "widgdows-glass-3840x2160.png";
    }
    function refresh() { scan.running = true }
    Component.onCompleted: refresh()
    Process {
        id: scan
        command: ["sh", "-c", "ls -1 " + w.dir + "photos/*.jpg " + w.dir + "photos/*.png 2>/dev/null; echo ---; ls -1 \"$HOME\"/Pictures/Wallpapers/* 2>/dev/null | grep -iE '\\.(jpe?g|png|webp)$'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("---");
                const list = s => s.split("\n").map(x => x.trim()).filter(x => x);
                w.photos = list(parts[0]).map(p => { const n = p.split("/").pop(); return { id: "photo:" + n.replace(/\.[a-z]+$/i, ""), title: w.title(n), path: p } });
                w.mine = list(parts[1] || "").map(p => ({ id: "file:" + p, title: w.title(p.split("/").pop()), path: p }));
            }
        }
    }
}
