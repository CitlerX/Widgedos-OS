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
    onEditingChanged: if (!editing) { selected = ""; picked = [] }
    // auto-align: snap to a grid and to the other widgets while dragging (saved in widgets.json)
    readonly property bool snap: data.snap
    function setSnap(on) { data.snap = on }
    readonly property int grid: 20               // grid step in 1080p pixels
    property var guides: []                      // lines to draw while dragging: [{ v: true, at: px }]
    // groups: widgets with the same `group` move together. Shift+click picks several.
    property var picked: []
    function pick(id) { picked = picked.indexOf(id) >= 0 ? picked.filter(x => x !== id) : picked.concat([id]) }
    property string dragGroup: ""
    property real dragDx: 0
    property real dragDy: 0
    function groupOf(id) { const it = itemOf(id); return it && it.group ? it.group : "" }
    function group(ids) { const g = "g" + Date.now(); save(items.map(i => ids.indexOf(i.id) >= 0 ? Object.assign({}, i, { group: g }) : i)); picked = [] }
    function ungroup(g) { save(items.map(i => { if (i.group !== g) return i; const n = Object.assign({}, i); delete n.group; return n })); picked = [] }
    // move several widgets at once: { id: [fx, fy] }
    function moveMany(pos) { save(items.map(i => pos[i.id] ? Object.assign({}, i, { x: Math.max(0, Math.min(0.95, pos[i.id][0])), y: Math.max(0, Math.min(0.92, pos[i.id][1])) }) : i)) }
    readonly property var items: data.items
    readonly property var board: data.board     // what the widgets in the Widgets panel remember (notes, to-dos, style): id -> settings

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
        { type: "face",     name: "Face",        hue: "system",   w: 260, h: 260 },
        { type: "code",     name: "Code your own", hue: "system", w: 300, h: 300, fields: [["code", "JavaScript: function render(ctx, frame) { … } (or ask your AI)", "function render(ctx, frame) {\n  // ripples of dots; change anything, or ask an AI for a new one\n  const n = 16, d = Math.min(frame.width, frame.height) / n;\n  ctx.fillStyle = frame.theme.color;\n  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {\n    const r = Math.hypot(x - n / 2, y - n / 2);\n    const k = (Math.sin(r - frame.time * 3) + 1) / 2;\n    ctx.globalAlpha = 0.15 + 0.85 * k;\n    ctx.beginPath(); ctx.arc((frame.width - d * n) / 2 + (x + 0.5) * d, (frame.height - d * n) / 2 + (y + 0.5) * d, d * 0.35, 0, 7); ctx.fill();\n  }\n}", "area"], ["fps", "Frames per second (1–60)", "30"]] },
        { type: "greeting", name: "Greeting",    hue: "clock",    w: 520, h: 170, glass: false, fields: [["label", "Your name", "from your account"]] },
        { type: "image",    name: "Picture",     hue: "photos",   w: 300, h: 220, fields: [["src", "Picture", "", "file"], ["folder", "…or a folder (slideshow)", "", "folder"], ["every", "Seconds per picture", "10"],
            ["fit", "Fit: cover, contain, stretch", "cover"], ["filter", "Filter: bw, sepia, blur, dim, vivid", ""], ["tint", "Tint colour", "#ff3b3b"], ["tintA", "Tint strength (0–100)", "0"], ["caption", "Caption", ""]] },
        { type: "custom",   name: "Custom (HTML/CSS)", hue: "system", w: 260, h: 150, fields: [["html", "HTML with <style> and {{tokens}}", "<style>b{font-size:34cqmin}</style><b>{{time}}</b><br>{{weekday}}", "area"], ["label", "{{label}}", ""], ["date", "Date for {{days}} / {{since}}", "2026-12-24"]] },
        // the Widgdows app's widgets (AppKit.qml + WApp.qml)
        {"type": "digital", "name": "Digital clock", "hue": "clock", "w": 300, "h": 150, "app": true},
        {"type": "date", "name": "Date", "hue": "calendar", "w": 220, "h": 120, "app": true},
        {"type": "worldclock", "name": "World clock (one city)", "hue": "clock", "w": 200, "h": 120, "app": true, "fields": [["label", "City name", "New York"], ["tz", "Time zone", "America/New_York"]]},
        {"type": "volume", "name": "Volume", "hue": "music", "w": 220, "h": 120, "app": true},
        {"type": "dayprogress", "name": "Day progress", "hue": "timer", "w": 220, "h": 120, "app": true},
        {"type": "weekbar", "name": "Week", "hue": "calendar", "w": 280, "h": 110, "app": true},
        {"type": "uptime", "name": "PC uptime", "hue": "system", "w": 200, "h": 120, "app": true},
        {"type": "binary", "name": "Binary clock", "hue": "clock", "w": 260, "h": 130, "app": true},
        {"type": "yeardots", "name": "Year in dots", "hue": "calendar", "w": 300, "h": 190, "app": true},
        {"type": "decimal", "name": "Swatch beats", "hue": "clock", "w": 220, "h": 120, "app": true},
        {"type": "disk", "name": "Disk", "hue": "system", "w": 180, "h": 120, "app": true},
        {"type": "yearprogress", "name": "Year progress", "hue": "timer", "w": 220, "h": 120, "app": true},
        {"type": "weeknum", "name": "Week number", "hue": "calendar", "w": 200, "h": 120, "app": true},
        {"type": "lyrics", "name": "Lyrics", "hue": "music", "w": 380, "h": 170, "app": true},
        {"type": "batt", "name": "Battery", "hue": "battery", "w": 220, "h": 120, "app": true},
        {"type": "cpu", "name": "Processor", "hue": "system", "w": 180, "h": 120, "app": true},
        {"type": "ram", "name": "Memory", "hue": "system", "w": 180, "h": 120, "app": true},
        {"type": "media", "name": "Now playing (text)", "hue": "music", "w": 300, "h": 120, "app": true},
        {"type": "text", "name": "Text", "hue": "notes", "w": 240, "h": 100, "app": true, "fields": [["text", "Text", "", "area"]]},
        {"type": "discord", "name": "Discord messages", "hue": "system", "w": 340, "h": 260, "app": true, "fields": [["token", "Bot token (kept private)", "paste it here"], ["channels", "Channel ids (comma separated)", ""], ["count", "How many", "4"]]},
        {"type": "crypto", "name": "Crypto prices", "hue": "timer", "w": 260, "h": 150, "app": true, "fields": [["coins", "Coins (comma separated)", "bitcoin,ethereum"], ["cur", "Currency", "usd"]]},
        {"type": "hn", "name": "Hacker News", "hue": "timer", "w": 300, "h": 180, "app": true, "fields": [["n", "How many", "4"]]},
        {"type": "reddit", "name": "Reddit", "hue": "calendar", "w": 300, "h": 180, "app": true, "fields": [["sub", "Subreddit", "worldnews"], ["n", "How many", "4"]]},
        {"type": "rss", "name": "News feed (RSS)", "hue": "calendar", "w": 320, "h": 180, "app": true, "fields": [["url", "Feed address", "https://feeds.bbci.co.uk/news/rss.xml"], ["n", "How many", "4"]]},
        {"type": "github", "name": "GitHub stars", "hue": "system", "w": 220, "h": 130, "app": true, "fields": [["repo", "Repository", "CitlerX/Widgdows-app"]]},
        {"type": "fx", "name": "Exchange rate", "hue": "battery", "w": 220, "h": 120, "app": true, "fields": [["from", "From", "EUR"], ["to", "To", "DKK"]]},
        {"type": "sun", "name": "Sunrise & sunset", "hue": "timer", "w": 220, "h": 120, "app": true, "fields": [["city", "City", "Copenhagen"]]},
        {"type": "aqi", "name": "Air quality", "hue": "battery", "w": 200, "h": 120, "app": true, "fields": [["city", "City", "Copenhagen"]]},
        {"type": "ping", "name": "Internet latency", "hue": "system", "w": 180, "h": 110, "app": true},
        {"type": "quake", "name": "Latest earthquake", "hue": "calendar", "w": 260, "h": 130, "app": true},
        {"type": "iss", "name": "Space station", "hue": "system", "w": 240, "h": 120, "app": true},
        {"type": "clip", "name": "Clipboard history", "hue": "system", "w": 260, "h": 170, "app": true, "fields": [["n", "How many", "4"]]},
        {"type": "pomo", "name": "Focus timer", "hue": "timer", "w": 200, "h": 140, "app": true, "fields": [["min", "Minutes", "25"]]},
        {"type": "stopwatch", "name": "Stopwatch", "hue": "timer", "w": 200, "h": 120, "app": true},
        {"type": "calc", "name": "Calculator", "hue": "system", "w": 220, "h": 320, "app": true},
        {"type": "gpu", "name": "GPU usage", "hue": "system", "w": 200, "h": 130, "app": true},
        {"type": "procs", "name": "Top processes", "hue": "system", "w": 220, "h": 190, "app": true, "fields": [["n", "How many", "5"]]},
        {"type": "counter", "name": "Counter", "hue": "weather", "w": 200, "h": 140, "app": true, "fields": [["label", "What", "Water"], ["step", "Step", "1"]]},
        {"type": "dice", "name": "Dice / coin", "hue": "music", "w": 150, "h": 150, "app": true, "fields": [["sides", "Sides (2 = coin)", "6"]]},
        {"type": "quote", "name": "Quote of the day", "hue": "notes", "w": 320, "h": 150, "app": true},
        {"type": "breathe", "name": "Breathing", "hue": "weather", "w": 200, "h": 200, "app": true},
        {"type": "wiki", "name": "On this day", "hue": "notes", "w": 320, "h": 170, "app": true, "fields": [["lang", "Wikipedia language", "en"]]},
        {"type": "stock", "name": "Stocks", "hue": "battery", "w": 240, "h": 170, "app": true, "fields": [["symbols", "Symbols", "aapl.us,msft.us,nvda.us"]]},
        {"type": "uv", "name": "UV index", "hue": "timer", "w": 200, "h": 120, "app": true, "fields": [["city", "City", "Copenhagen"]]},
        {"type": "wind", "name": "Wind", "hue": "weather", "w": 200, "h": 120, "app": true, "fields": [["city", "City", "Copenhagen"]]},
        {"type": "flip", "name": "Flip clock", "hue": "clock", "w": 300, "h": 150, "app": true},
        {"type": "wordclock", "name": "Word clock", "hue": "clock", "w": 300, "h": 280, "app": true},
        {"type": "ledclock", "name": "LED clock", "hue": "clock", "w": 320, "h": 120, "app": true},
        {"type": "tearcal", "name": "Tear-off calendar", "hue": "calendar", "w": 180, "h": 200, "app": true},
        {"type": "rings", "name": "Activity rings", "hue": "system", "w": 220, "h": 220, "app": true},
        {"type": "habit", "name": "Habit tracker", "hue": "battery", "w": 300, "h": 180, "app": true, "fields": [["habits", "Habits (comma separated)", "Workout,Read,No sugar"]]},
        {"type": "goal", "name": "Goal progress", "hue": "battery", "w": 260, "h": 140, "app": true, "fields": [["label", "Goal", "Project"], ["from", "Start (YYYY-MM-DD)", "2026-12-01"], ["to", "End (YYYY-MM-DD)", "2026-12-31"]]},
        {"type": "age", "name": "Live age", "hue": "calendar", "w": 260, "h": 120, "app": true, "fields": [["birth", "Birthday (YYYY-MM-DD)", "2000-01-01"]]},
        {"type": "ball", "name": "Magic 8-ball", "hue": "system", "w": 200, "h": 200, "app": true},
        {"type": "wotd", "name": "Word of the day", "hue": "notes", "w": 300, "h": 150, "app": true},
        {"type": "timetable", "name": "Timetable", "hue": "calendar", "w": 300, "h": 320, "app": true, "fields": [["mon", "Monday", "08:00-08:45 Danish, 08:50-09:35 Math"], ["tue", "Tuesday", ""], ["wed", "Wednesday", ""], ["thu", "Thursday", ""], ["fri", "Friday", ""]]},
        {"type": "macbatt", "name": "Batteries & usage", "hue": "battery", "w": 330, "h": 160, "app": true},
        {"type": "cpugraph", "name": "CPU & RAM graph", "hue": "system", "w": 320, "h": 160, "app": true},
        {"type": "newyear", "name": "New Year countdown", "hue": "timer", "w": 340, "h": 140, "app": true},
        {"type": "lockclock", "name": "Lock screen clock", "hue": "clock", "w": 520, "h": 220, "app": true, "glass": false},
        {"type": "gradclock", "name": "Gradient clock", "hue": "clock", "w": 340, "h": 180, "app": true, "fields": [["g", "Colours: sunset, ocean, aurora, candy, mono", "sunset"]]},
        {"type": "dayring", "name": "Day, week, month, year", "hue": "timer", "w": 340, "h": 170, "app": true},
        {"type": "sunarc", "name": "Sun arc", "hue": "timer", "w": 320, "h": 170, "app": true, "fields": [["city", "City", "Copenhagen"]]},
        {"type": "worldlist", "name": "World clock list", "hue": "clock", "w": 300, "h": 200, "app": true, "fields": [["zones", "Time zones (comma separated)", "Europe/Copenhagen,America/New_York,Asia/Tokyo"]]},
        {"type": "qtoggles", "name": "Quick toggles", "hue": "system", "w": 340, "h": 130, "app": true},
        {"type": "typodate", "name": "Big date", "hue": "calendar", "w": 340, "h": 200, "app": true},
        {"type": "weekend", "name": "Weekend countdown", "hue": "music", "w": 260, "h": 140, "app": true, "fields": [["day", "Weekend starts on day (1=Mon … 5=Fri)", "5"], ["hour", "At hour", "16"]]},
        {"type": "workday", "name": "Workday / school day", "hue": "timer", "w": 300, "h": 120, "app": true, "fields": [["from", "From", "08:00"], ["to", "To", "16:00"]]},
        {"type": "since", "name": "Days since", "hue": "calendar", "w": 240, "h": 140, "app": true, "fields": [["label", "What", "Days since we met"], ["date", "Date (YYYY-MM-DD)", "2025-06-01"]]},
        {"type": "countlist", "name": "Countdowns list", "hue": "calendar", "w": 300, "h": 200, "app": true, "fields": [["items", "Dates and names (comma separated)", "2026-12-24 Christmas Eve, 2026-12-31 New Year"]]},
        {"type": "player", "name": "Music player", "hue": "music", "w": 360, "h": 140, "app": true},
        {"type": "apps", "name": "App shortcuts", "hue": "system", "w": 280, "h": 130, "app": true, "fields": [["apps", "Apps (comma separated)", "firefox,org.gnome.Nautilus,kitty,code"]]},
        {"type": "sticky", "name": "Sticky note", "hue": "notes", "w": 220, "h": 200, "app": true, "fields": [["text", "Text", "Remember: call the dentist", "area"]]},
        {"type": "maccal", "name": "Calendar (wide)", "hue": "calendar", "w": 330, "h": 160, "app": true},
        {"type": "macstocks", "name": "Stocks (big)", "hue": "battery", "w": 330, "h": 200, "app": true, "fields": [["symbols", "Symbols", "aapl.us,msft.us,nvda.us,tsla.us"]]},
        {"type": "birthday", "name": "Next birthday", "hue": "calendar", "w": 260, "h": 140, "app": true, "fields": [["name", "Whose", "My birthday"], ["birth", "Birthday (YYYY-MM-DD)", "2010-06-01"]]},
        {"type": "focus", "name": "Focus", "hue": "system", "w": 420, "h": 130, "app": true, "fields": [["text", "What are you doing?", "Finish the essay"]]}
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
    // change one widget's settings; ids from the Widgets panel start with "board-" and are not in items
    function edit(id, change) {
        if (id.startsWith("board-")) { const b = Object.assign({}, board); b[id] = change(b[id] || {}); data.board = b }
        else save(items.map(i => i.id === id ? change(i) : i));
    }
    function setStyle(id, key, value) {
        edit(id, i => { const n = Object.assign({}, i); if (value === undefined || value === "") delete n[key]; else n[key] = value; return n });
    }
    // panel entries are "notes", or "notes#<number>" for a second one, so each keeps its own content when others come and go
    function boardAdd(type) { Prefs.boardWidgets = Prefs.boardWidgets.concat([Prefs.boardWidgets.indexOf(type) >= 0 ? type + "#" + Date.now() : type]) }
    function boardRemove(index) {
        const l = Prefs.boardWidgets.slice(), id = "board-" + l.splice(index, 1)[0], b = Object.assign({}, board);
        delete b[id]; data.board = b; Prefs.boardWidgets = l;
    }
    function clearStyle(id) { save(items.map(i => { if (i.id !== id) return i; const n = Object.assign({}, i); for (const k of ["hue", "strength", "radius", "font", "scale", "fin", "ink"]) delete n[k]; return n })) }
    function duplicate(id) {
        const it = items.find(i => i.id === id); if (!it) return;
        const n = Object.assign({}, it, { id: it.type + "-" + Date.now(), x: Math.min(0.9, it.x + 0.02), y: Math.min(0.9, it.y + 0.03) }); delete n.group;
        save(items.concat([n])); selected = n.id;
    }
    function itemOf(id) { return items.find(i => i.id === id) || null }
    function setNote(id, text) { edit(id, i => Object.assign({}, i, { note: text })) }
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
    // ── colour themes (the app's Colors tab): one colour or a palette for every widget, plus the accent ──
    readonly property var themes: [
        { name: "Midnight", cols: ["#1c2a4a"], accent: "#0a84ff", strength: 0.6 }, { name: "Crimson", cols: ["#a3232b"], accent: "#ff375f", strength: 0.6 },
        { name: "Ocean", cols: ["#0a6c8f", "#1c4f8c"], accent: "#64d2ff", strength: 0.55 }, { name: "Forest", cols: ["#1f6b3a", "#2f5d2a"], accent: "#30d158", strength: 0.55 },
        { name: "Sunset", cols: ["#ff7a59", "#ff3d77", "#ff9f0a"], accent: "#ff9f0a", strength: 0.5 }, { name: "Lavender", cols: ["#6a5acd", "#bf5af2"], accent: "#bf5af2", strength: 0.5 },
        { name: "Rainbow", cols: ["#0a84ff", "#ff375f", "#30d158", "#ff9f0a", "#bf5af2", "#64d2ff"], accent: "#0a84ff", strength: 0.45 },
        { name: "Mono", cols: ["#1c1c1e"], accent: "#8e8e93", strength: 0.7 }, { name: "Light", cols: ["#ffffff"], accent: "#0a84ff", strength: 0.75, ink: "#1d1d1f" },
        { name: "Clear glass", cols: [""], accent: "#0a84ff", strength: 0 }
    ]
    function applyTheme(t) {
        save(items.map((i, n) => { const x = Object.assign({}, i); const c = t.cols[n % t.cols.length];
            if (c) x.hue = c; else delete x.hue; x.strength = t.strength; if (t.ink) x.ink = t.ink; else delete x.ink; return x }));
        if (t.accent) Prefs.accent = t.accent;
    }
    function applyPreset(p) {
        if (p.layout && p.layout !== Prefs.layout) { Prefs.layout = p.layout; Prefs.reloadHypr() }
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
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) { data.items = Prefs.mac ? w.macDefaults : w.defaults; writeAdapter() } }
        JsonAdapter {
            id: data
            property var items: []
            property var board: ({})
            property bool snap: true
        }
    }
}
