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
    property string galleryTab: "Widgets"
    property string selected: ""      // the widget being styled in the editor
    onEditingChanged: if (!editing) selected = ""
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
        { type: "timer",    name: "Timers",      hue: "timer",    w: 300, h: 170 },
        { type: "world",    name: "World clock", hue: "clock",    w: 300, h: 170, fields: [["zones", "Time zones (comma separated)", "Europe/London,America/New_York,Asia/Tokyo"]] },
        { type: "countdown", name: "Countdown",  hue: "calendar", w: 220, h: 170, fields: [["label", "What", "Christmas Eve"], ["date", "Date (YYYY-MM-DD)", "2026-12-24"]] },
        { type: "todo",     name: "To do",       hue: "system",   w: 300, h: 240 },
        { type: "progress", name: "Progress",    hue: "timer",    w: 300, h: 170 },
        { type: "moon",     name: "Moon",        hue: "system",   w: 170, h: 170 },
        { type: "greeting", name: "Greeting",    hue: "clock",    w: 520, h: 170, glass: false, fields: [["label", "Your name", "from your account"]] }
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
    function setStyle(id, key, value) {
        save(items.map(i => { if (i.id !== id) return i; const n = Object.assign({}, i); if (value === undefined || value === "") delete n[key]; else n[key] = value; return n }));
    }
    function clearStyle(id) { save(items.map(i => { if (i.id !== id) return i; const n = Object.assign({}, i); for (const k of ["hue", "strength", "radius", "font", "scale"]) delete n[k]; return n })) }
    function duplicate(id) {
        const it = items.find(i => i.id === id); if (!it) return;
        const n = Object.assign({}, it, { id: it.type + "-" + Date.now(), x: Math.min(0.9, it.x + 0.02), y: Math.min(0.9, it.y + 0.03) });
        save(items.concat([n])); selected = n.id;
    }
    function itemOf(id) { return items.find(i => i.id === id) || null }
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

    // ── presets: whole desktops (layout, widgets with their style, wallpaper, accent) ──
    readonly property string presetDir: Quickshell.env("HOME") + "/.config/widgdows/presets"
    property var userPresets: []      // [{ name, file, layout, wallpaper, accent, items }]
    readonly property var builtIn: [
        { name: "Orchard", layout: "orchard", items: defaults },
        { name: "macOS", layout: "mac", items: macDefaults },
        { name: "Minimal", layout: "orchard", items: [{ id: "clock-mn", type: "clock", x: 0.055, y: 0.22 }] },
        { name: "Dashboard", layout: "orchard", items: [
            { id: "system-d", type: "system", x: 0.05, y: 0.10 }, { id: "battery-d", type: "battery", x: 0.23, y: 0.10 },
            { id: "calendar-d", type: "calendar", x: 0.41, y: 0.10 }, { id: "weather-d", type: "weather", x: 0.59, y: 0.10 },
            { id: "analog-d", type: "analog", x: 0.69, y: 0.10 }, { id: "timer-d", type: "timer", x: 0.05, y: 0.42 },
            { id: "progress-d", type: "progress", x: 0.21, y: 0.42 }, { id: "world-d", type: "world", x: 0.38, y: 0.42 },
            { id: "todo-d", type: "todo", x: 0.55, y: 0.42 }, { id: "vinyl-d", type: "vinyl", x: 0.05, y: 0.62 }] },
        { name: "Music", layout: "orchard", items: [
            { id: "vinyl-mu", type: "vinyl", x: 0.30, y: 0.30, scale: 1.5 }, { id: "clock-mu", type: "clock", x: 0.05, y: 0.15, scale: 0.7 },
            { id: "moon-mu", type: "moon", x: 0.70, y: 0.62 }] },
        { name: "Cozy", layout: "orchard", items: [
            { id: "greet-c", type: "greeting", x: 0.06, y: 0.12, font: "serif" }, { id: "notes-c", type: "notes", x: 0.06, y: 0.32, hue: "#ffd60a", font: "serif" },
            { id: "moon-c", type: "moon", x: 0.24, y: 0.32 }, { id: "cal-c", type: "calendar", x: 0.70, y: 0.12, hue: "#ff9f0a", font: "serif" },
            { id: "photos-c", type: "photos", x: 0.70, y: 0.43 }, { id: "count-c", type: "countdown", x: 0.37, y: 0.32, label: "Christmas", date: new Date().getFullYear() + "-12-24" }] }
    ]
    function applyPreset(p) {
        if (p.layout) Prefs.layout = p.layout;
        if (p.wallpaper) Prefs.wallpaper = p.wallpaper;
        if (p.accent) Prefs.accent = p.accent;
        save(JSON.parse(JSON.stringify(p.items)));
        selected = "";
    }
    function savePreset(name) {
        name = name.trim(); if (!name) return;
        const file = presetDir + "/" + name.replace(/[^A-Za-z0-9 ._-]/g, "").replace(/ +/g, "-").toLowerCase() + ".json";
        presetWriter.path = file;
        presetWriter.setText(JSON.stringify({ name: name, layout: Prefs.layout, wallpaper: Prefs.wallpaper, accent: Prefs.accent, items: items }, null, 1));
        listLater.restart();
    }
    function deletePreset(p) { Quickshell.execDetached(["rm", "-f", p.file]); listLater.restart() }
    function listPresets() { lister.running = true }
    Component.onCompleted: { Quickshell.execDetached(["mkdir", "-p", presetDir]); listLater.restart() }
    Timer { id: listLater; interval: 300; onTriggered: w.listPresets() }
    FileView { id: presetWriter; blockWrites: false; atomicWrites: true }
    Process {
        id: lister
        command: ["sh", "-c", "for f in \"$1\"/*.json; do [ -f \"$f\" ] || continue; printf '%s\\t' \"$f\"; tr -d '\\n' < \"$f\"; echo; done", "sh", w.presetDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const l of text.split("\n")) {
                    const t = l.indexOf("\t"); if (t < 0) continue;
                    try { const p = JSON.parse(l.slice(t + 1)); if (p && p.items) { p.file = l.slice(0, t); out.push(p) } } catch (e) {}
                }
                w.userPresets = out;
            }
        }
    }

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
