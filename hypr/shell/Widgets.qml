pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Orchard desktop widgets: what is on the desktop and where (~/.config/widgdows/widgets.json).
// Positions are fractions of the screen, so the layout fits any resolution.
Singleton {
    id: w
    property bool editing: false
    property bool galleryOpen: false
    property bool dragging: false
    readonly property var items: data.items

    // the gallery: type, name, colour, size in units of 1080p pixels
    readonly property var kinds: [
        { type: "clock",    name: "Dot clock",   hue: "clock",    w: 520, h: 560, glass: false },
        { type: "analog",   name: "Clock",       hue: "clock",    w: 200, h: 200 },
        { type: "calendar", name: "Calendar",    hue: "calendar", w: 320, h: 300 },
        { type: "calendar", name: "Calendar (small)", hue: "calendar", w: 170, h: 170, opts: { small: true } },
        { type: "weather",  name: "Weather",     hue: "weather",  w: 170, h: 170 },
        { type: "vinyl",    name: "Now playing", hue: "music",    w: 420, h: 200 },
        { type: "battery",  name: "Batteries",   hue: "battery",  w: 320, h: 150 },
        { type: "system",   name: "System",      hue: "system",   w: 320, h: 170 },
        { type: "photos",   name: "Photos",      hue: "photos",   w: 320, h: 240 },
        { type: "photos",   name: "Photos (wide)", hue: "photos", w: 352, h: 170, opts: { wide: true } },
        { type: "notes",    name: "Notes",       hue: "notes",    w: 300, h: 240 },
        { type: "timer",    name: "Timers",      hue: "timer",    w: 300, h: 170 }
    ]
    function kind(t) { for (const k of kinds) if (k.type === t) return k; return kinds[0] }

    function save(list) { data.items = list }
    function add(type, fx, fy, opts) {
        const list = items.slice();
        const id = type + "-" + Date.now();
        list.push(Object.assign({ id: id, type: type, x: fx === undefined ? 0.4 : fx, y: fy === undefined ? 0.35 : fy, note: "" }, opts || {}));
        save(list); return id;
    }
    function remove(id) { save(items.filter(i => i.id !== id)) }
    function move(id, fx, fy) { save(items.map(i => i.id === id ? Object.assign({}, i, { x: Math.max(0, Math.min(0.95, fx)), y: Math.max(0, Math.min(0.92, fy)) }) : i)) }
    function setNote(id, text) { save(items.map(i => i.id === id ? Object.assign({}, i, { note: text }) : i)) }
    function reset() { save(Prefs.mac ? macDefaults : defaults) }
    // the macOS layout: small calendar and weather in the top-left corner, a wide photo under them
    readonly property var macDefaults: [
        { id: "calendar-m", type: "calendar", small: true, x: 0.009, y: 0.046 },
        { id: "weather-m", type: "weather", x: 0.104, y: 0.046 },
        { id: "photos-m", type: "photos", wide: true, x: 0.009, y: 0.215 }
    ]
    function usePreset(name) { save(name === "mac" ? macDefaults : defaults) }

    // the Orchard layout from the screenshot: big clock left, colourful cards right
    readonly property var defaults: [
        { id: "clock-1", type: "clock", x: 0.055, y: 0.20 },
        { id: "vinyl-1", type: "vinyl", x: 0.70, y: 0.12 },
        { id: "calendar-1", type: "calendar", x: 0.70, y: 0.34 },
        { id: "analog-1", type: "analog", x: 0.875, y: 0.34 },
        { id: "battery-1", type: "battery", x: 0.70, y: 0.62 },
        { id: "system-1", type: "system", x: 0.52, y: 0.62 }
    ]

    FileView {
        path: Quickshell.env("HOME") + "/.config/widgdows/widgets.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) { data.items = w.defaults; writeAdapter() } }
        JsonAdapter {
            id: data
            property var items: []
        }
    }
}
