pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire

// The Widgdows app's widgets, for Widgdows OS. Each one is described here as data (what to show) and drawn
// by WApp.qml with a handful of layouts: a big number, rows, a list, text, dots, letters, rings, a graph...
Singleton {
    id: k
    // ── clocks and system numbers everything shares ──
    property date now: new Date()
    property int tick: 0
    Timer { interval: 1000; running: true; repeat: true; onTriggered: { k.now = new Date(); k.tick++; k.sample() } }
    property var cpuHist: []
    property var ramHist: []
    function sample() {
        cpuHist = cpuHist.concat([Sys.cpu]).slice(-60); ramHist = ramHist.concat([Sys.ram]).slice(-60);
        if (tick % 30 === 1) { up.reload(); df.running = true }
    }
    FileView { id: up; path: "/proc/uptime" }
    readonly property real uptime: { tick; const t = up.text(); return t ? parseFloat(t) : 0 }
    property real disk: 0
    property string diskText: ""
    Process {
        id: df; running: true
        command: ["sh", "-c", "df -h / | awk 'NR==2 {print $5\" \"$3\" \"$2}'"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim().split(" "); k.disk = parseInt(p[0]) / 100; k.diskText = (p[1] || "") + " of " + (p[2] || "") } }
    }
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [k.sink] }
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: !!(sink && sink.audio && sink.audio.muted)

    // time in other zones: asks `date` once an hour per zone, then counts from UTC
    property var tzOff: ({})
    readonly property var tzAsked: ({})
    function tzDate(z) {
        if (!tzAsked[z] || Date.now() - tzAsked[z] > 36e5) { tzAsked[z] = Date.now(); tzQueue.list.push(z); tzLater.restart() }
        const off = tzOff[z]; if (off === undefined) return null;
        return new Date(now.getTime() + (off + now.getTimezoneOffset()) * 60000);
    }
    readonly property var tzQueue: ({ list: [] })   // plain object: asking from inside a binding must not change a property
    Timer { id: tzLater; interval: 50; onTriggered: { tzq.zones = tzQueue.list.splice(0); tzq.running = true } }
    Process {
        id: tzq
        property var zones: []
        command: ["sh", "-c", "for z; do printf '%s %s\\n' \"$z\" \"$(TZ=\"$z\" date +%z)\"; done", "sh"].concat(zones)
        stdout: StdioCollector {
            onStreamFinished: {
                const o = Object.assign({}, k.tzOff);
                for (const l of text.split("\n")) { const p = l.trim().split(" "); if (p.length === 2 && /^[+-]\d{4}$/.test(p[1])) { const s = p[1][0] === "-" ? -1 : 1; o[p[0]] = s * (parseInt(p[1].slice(1, 3)) * 60 + parseInt(p[1].slice(3))) } }
                k.tzOff = o;
            }
        }
    }

    // ── state that is not saved (stopwatch, focus timer, dice, 8-ball, calculator) ──
    readonly property var st: ({})
    property int rev: 0
    function stOf(id) { return st[id] || (st[id] = {}) }
    function poke() { rev++ }

    // ── helpers ──
    readonly property var quotes: [["Well begun is half done.", "Aristotle"], ["The unexamined life is not worth living.", "Socrates"], ["You have power over your mind, not outside events.", "Marcus Aurelius"], ["We suffer more in imagination than in reality.", "Seneca"], ["A journey of a thousand miles begins with a single step.", "Lao Tzu"], ["Time is what we want most, but what we use worst.", "William Penn"], ["Lost time is never found again.", "Benjamin Franklin"], ["The only way out is through.", "Robert Frost"], ["Simplicity is the ultimate sophistication.", "Leonardo da Vinci"], ["What we think, we become.", "Buddha"], ["Fall seven times, stand up eight.", "Japanese proverb"], ["Do what you can, with what you have, where you are.", "Theodore Roosevelt"], ["It always seems impossible until it is done.", "Nelson Mandela"], ["Knowing yourself is the beginning of all wisdom.", "Aristotle"], ["The best time to plant a tree was 20 years ago. The second best time is now.", "Proverb"], ["Waste no more time arguing what a good man should be. Be one.", "Marcus Aurelius"], ["No rain, no flowers.", "Proverb"], ["Nothing great was ever achieved without enthusiasm.", "Ralph Waldo Emerson"], ["Be yourself; everyone else is already taken.", "Oscar Wilde"], ["Slow and steady wins the race.", "Aesop"], ["Hope for the best, prepare for the worst.", "Proverb"], ["The obstacle is the way.", "Marcus Aurelius"]]
    readonly property var ball: ["It is certain.", "Without a doubt.", "Yes, definitely.", "You may rely on it.", "Most likely.", "Outlook good.", "Signs point to yes.", "Reply hazy, try again.", "Ask again later.", "Better not tell you now.", "Cannot predict now.", "Don't count on it.", "My reply is no.", "Outlook not so good.", "Very doubtful."]
    readonly property var wotd: [["serendipity", "finding something good without looking for it"], ["petrichor", "the smell of rain on dry earth"], ["sonder", "realising every passer-by has a life as full as yours"], ["hygge", "cosy, warm contentment"], ["ephemeral", "lasting a very short time"], ["luminous", "full of or giving off light"], ["halcyon", "calm, peaceful and happy"], ["mellifluous", "sweet and smooth to hear"], ["sanguine", "optimistic, especially in a hard situation"], ["solitude", "the state of being alone, often by choice"], ["eloquence", "fluent, persuasive speaking or writing"], ["wanderlust", "a strong desire to travel"], ["resilience", "the ability to recover quickly"], ["aurora", "natural light in the polar sky"], ["zenith", "the highest point"], ["nostalgia", "a fond longing for the past"], ["quintessential", "the most perfect example of something"], ["vellichor", "the wistful feel of a used bookshop"], ["kismet", "destiny or fate"], ["ineffable", "too great to be put into words"], ["limerence", "the state of being infatuated"], ["epiphany", "a sudden moment of understanding"], ["incandescent", "glowing with heat; brilliant"], ["meraki", "doing something with soul and love"], ["susurrus", "a soft whispering sound"], ["euphoria", "intense happiness"], ["labyrinth", "a complicated maze"], ["tranquil", "free from disturbance"], ["effervescent", "bubbly and lively"], ["cynosure", "the centre of attention"]]
    readonly property var wcRows: ["ITLISASAMPM", "ACQUARTERDC", "TWENTYFIVEX", "HALFSTENFTO", "PASTERUNINE", "ONESIXTHREE", "FOURFIVETWO", "EIGHTELEVEN", "SEVENTWELVE", "TENSEOCLOCK"]
    function p2(n) { return (n < 10 ? "0" : "") + n }
    function hm(d) { return Prefs.clock24 ? p2(d.getHours()) + ":" + p2(d.getMinutes()) : ((d.getHours() % 12) || 12) + ":" + p2(d.getMinutes()) }
    function pct(v) { return Math.round(v * 100) + "%" }
    function dayOfYear(d) { return Math.floor((d - new Date(d.getFullYear(), 0, 0)) / 864e5) }
    function week(d) { const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate())); const n = t.getUTCDay() || 7; t.setUTCDate(t.getUTCDate() + 4 - n); return Math.ceil(((t - new Date(Date.UTC(t.getUTCFullYear(), 0, 1))) / 864e5 + 1) / 7) }
    function days(a, b) { return Math.round((new Date(b.getFullYear(), b.getMonth(), b.getDate()) - new Date(a.getFullYear(), a.getMonth(), a.getDate())) / 864e5) }
    function dateOf(s) { const m = /^(\d{4})-(\d\d)-(\d\d)/.exec(String(s || "")); return m ? new Date(+m[1], +m[2] - 1, +m[3]) : null }
    function dur(sec) { sec = Math.max(0, Math.floor(sec)); const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60); return d ? d + "d " + h + "h" : h ? h + "h " + m + "m" : m + "m " + (sec % 60) + "s" }
    function mmss(sec) { sec = Math.max(0, Math.round(sec)); return p2(Math.floor(sec / 60)) + ":" + p2(sec % 60) }
    function err(x) { return !x || x.error }
    function lines(s) { return String(s || "").split(/\n|,/).map(x => x.trim()).filter(x => x) }
    function money(v) { return v === null || v === undefined ? "–" : v >= 1000 ? Math.round(v).toLocaleString(Qt.locale("en_US"), "f", 0) : v >= 1 ? v.toFixed(2) : v.toPrecision(3) }
    function sign(v) { return (v >= 0 ? "+" : "") + (+v).toFixed(2) + "%" }
    function wxText(c) { return c === 0 ? "Clear" : c <= 2 ? "Partly cloudy" : c === 3 ? "Cloudy" : c <= 48 ? "Fog" : c <= 67 ? "Rain" : c <= 77 ? "Snow" : c <= 82 ? "Showers" : c <= 86 ? "Snow showers" : "Thunder" }
    function compass(deg) { return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Math.round(deg / 45) % 8] }

    // defaults for each widget (the same as the app's)
    readonly property var defaults: ({
        worldclock: { tz: "America/New_York", label: "New York" }, greeting: { name: "" }, weather: { city: "Copenhagen" },
        count: { label: "", date: "" }, text: { text: "Double-click to write in the widget settings" },
        discord: { channels: "", count: 4 }, crypto: { coins: "bitcoin,ethereum", cur: "usd" }, hn: { n: 4 }, reddit: { sub: "worldnews", n: 4 },
        rss: { url: "https://feeds.bbci.co.uk/news/rss.xml", n: 4 }, github: { repo: "CitlerX/Widgdows-app" }, fx: { from: "EUR", to: "DKK" },
        sun: { city: "Copenhagen" }, aqi: { city: "Copenhagen" }, clip: { n: 4 }, pomo: { min: 25 }, procs: { n: 5 },
        counter: { label: "Water", step: 1, daily: true }, dice: { sides: 6 }, wiki: { lang: "en" }, stock: { symbols: "aapl.us,msft.us,nvda.us" },
        uv: { city: "Copenhagen" }, wind: { city: "Copenhagen" }, flip: { sec: false },
        habit: { habits: "Workout\nRead\nNo sugar" }, goal: { label: "Project", from: "2026-12-01", to: "2026-12-31" }, age: { birth: "2000-01-01" },
        timetable: { mon: "08:00-08:45 Danish\n08:50-09:35 Math\n10:00-10:45 French\n10:50-11:35 English\n12:15-13:00 History", tue: "08:00-09:35 Math\n10:00-11:35 Physics\n12:15-13:00 Danish",
            wed: "08:00-08:45 French\n08:50-10:25 Biology\n10:50-12:25 PE", thu: "08:00-09:35 Danish\n10:00-10:45 English\n10:50-12:25 Art", fri: "08:00-08:45 Math\n08:50-09:35 French\n10:00-11:35 Social studies" },
        macremind: { title: "Reminders", items: "Buy milk\nCall the dentist\nx Pay the rent\nBook flights" }, macstocks: { symbols: "aapl.us,msft.us,nvda.us,tsla.us" },
        gradclock: { g: "sunset" }, sunarc: { city: "Copenhagen" }, worldlist: { zones: "Europe/Copenhagen\nAmerica/New_York\nAsia/Tokyo\nAustralia/Sydney" },
        weekend: { day: 5, hour: 16 }, workday: { from: "08:00", to: "16:00" }, since: { label: "Days since we met", date: "2025-06-01" },
        sticky: { text: "Remember:\n- call the dentist\n- back up photos" }, birthday: { name: "My birthday", birth: "2010-06-01" },
        apps: { apps: "firefox,org.gnome.Nautilus,kitty,code" },
        countlist: { items: "2026-12-24 Christmas Eve\n2026-12-31 New Year\n2027-02-15 Winter break" }, focus: { text: "Finish the essay" }
    })
    function opts(type, item) { return Object.assign({}, defaults[type] || {}, item || {}) }

    // ── what each widget shows ──
    function spec(type, o, id) {
        tick; rev;
        const d = now, s = stOf(id);
        switch (type) {
        case "digital": return { kind: "stat", big: hm(d), sub: Qt.formatDate(d, "dddd d MMMM") };
        case "date": return { kind: "stat", big: String(d.getDate()), sub: Qt.formatDate(d, "dddd · MMMM") };
        case "worldclock": { const t = tzDate(o.tz); return { kind: "stat", big: t ? hm(t) : "--:--", sub: o.label || o.tz } }
        case "volume": return { kind: "stat", big: muted ? "Muted" : pct(volume), sub: "Volume", bar: volume };
        case "dayprogress": { const p = (d.getHours() * 60 + d.getMinutes()) / 1440; return { kind: "stat", big: pct(p), sub: "Today", bar: p } }
        case "weekbar": return { kind: "week" };
        case "uptime": return { kind: "stat", big: dur(uptime), sub: "Uptime" };
        case "binary": { const v = [d.getHours(), d.getMinutes(), d.getSeconds()], c = []; for (const n of v) for (let i = 5; i >= 0; i--) c.push((n >> i) & 1); return { kind: "dots", cols: 6, cells: c, sub: hm(d) + ":" + p2(d.getSeconds()) } }
        case "yeardots": { const y = d.getFullYear(), n = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0 ? 366 : 365, t = dayOfYear(d), c = []; for (let i = 0; i < n; i++) c.push(i < t - 1 ? 1 : i === t - 1 ? 2 : 0); return { kind: "dots", cols: 27, cells: c, small: true, sub: t + " / " + n } }
        case "decimal": { const b = Math.floor(((d.getUTCHours() + 1) % 24 * 3600 + d.getUTCMinutes() * 60 + d.getUTCSeconds()) / 86.4); return { kind: "stat", big: "@" + b, sub: "Swatch beats" } }
        case "disk": return { kind: "stat", big: pct(disk), sub: "Disk · " + diskText, bar: disk };
        case "yearprogress": { const y = d.getFullYear(), p = (d - new Date(y, 0, 1)) / (new Date(y + 1, 0, 1) - new Date(y, 0, 1)); return { kind: "stat", big: pct(p), sub: String(y), bar: p } }
        case "weeknum": return { kind: "stat", big: String(week(d)), sub: "Week" };
        case "lyrics": return { kind: "lyrics" };
        case "batt": return Sys.hasBattery ? { kind: "stat", big: pct(Sys.battery), sub: Sys.charging ? "Charging" : "On battery", bar: Sys.battery } : { kind: "stat", big: "—", sub: "No battery" };
        case "cpu": return { kind: "stat", big: pct(Sys.cpu), sub: "Processor", bar: Sys.cpu };
        case "ram": return { kind: "stat", big: pct(Sys.ram), sub: "Memory", bar: Sys.ram };
        case "media": return Player.title ? { kind: "stat", top: Player.playing ? "Playing" : "Paused", big: Player.title, sub: Player.artist, bigSize: 0.45 } : { kind: "stat", big: "—", sub: "Nothing playing" };
        case "text": return { kind: "text", text: o.text };
        case "discord": {
            const r = Feeds.get("discord", o.channels);
            if (r && r.error === "notoken") return { kind: "text", title: "Discord", text: "Paste your bot token and channel ids in this widget's settings." };
            if (r && r.error === "nochannel") return { kind: "text", title: "Discord", text: "Add channel ids in this widget's settings." };
            if (err(r)) return { kind: "text", title: "Discord", text: r ? "Can't reach Discord right now." : "…" };
            return { kind: "list", title: "Discord", items: r.msgs.slice(0, +o.count || 4).map(m => ({ a: m.name + (m.ch ? "  " + m.ch : ""), b: m.text })) };
        }
        case "crypto": { const r = Feeds.get("crypto", o.coins + "|" + o.cur); if (err(r)) return { kind: "text", title: "Crypto", text: r ? "Offline" : "…" };
            return { kind: "rows", title: "Crypto", rows: r.map(c => ({ l: c.id.charAt(0).toUpperCase() + c.id.slice(1), r: money(c.price) + " " + o.cur.toUpperCase(), c: c.ch === null ? "" : c.ch >= 0 ? "#30d158" : "#ff453a", s: c.ch === null ? "" : sign(c.ch) })) } }
        case "hn": { const r = Feeds.get("hn", o.n); return err(r) ? { kind: "text", title: "Hacker News", text: r ? "Offline" : "…" } : { kind: "list", title: "Hacker News", items: r.map(x => ({ a: x.title, b: x.score + " points" })) } }
        case "reddit": { const r = Feeds.get("reddit", o.sub); return err(r) ? { kind: "text", title: "r/" + o.sub, text: r ? "Offline" : "…" } : { kind: "list", title: "r/" + o.sub, items: r.slice(0, +o.n || 4).map(x => ({ a: x.title, b: x.score + " · " + x.n + " comments" })) } }
        case "rss": { const r = Feeds.get("rss", o.url); return err(r) ? { kind: "text", title: "News", text: r ? "Can't read that feed" : "…" } : { kind: "list", title: "News", items: r.slice(0, +o.n || 4).map(x => ({ a: x.title, b: x.date || "" })) } }
        case "github": { const r = Feeds.get("github", o.repo); return err(r) ? { kind: "stat", big: "—", sub: o.repo } : { kind: "stat", top: r.name, big: "★ " + r.stars, sub: r.forks + " forks · " + r.issues + " issues" } }
        case "fx": { const r = Feeds.get("fx", o.from + "|" + o.to); return err(r) ? { kind: "stat", big: "—", sub: o.from + " → " + o.to } : { kind: "stat", big: (+r.rate).toFixed(r.rate >= 10 ? 2 : 4), sub: "1 " + o.from + " in " + o.to } }
        case "sun": { const r = Feeds.get("sun", o.city); return err(r) ? { kind: "stat", big: "—", sub: o.city } : { kind: "rows", title: r.city, rows: [{ l: "Sunrise", r: r.rise }, { l: "Sunset", r: r.set }] } }
        case "aqi": { const r = Feeds.get("aqi", o.city); if (err(r)) return { kind: "stat", big: "—", sub: "Air quality" };
            const lv = r.aqi <= 20 ? ["Good", "#30d158"] : r.aqi <= 40 ? ["Fair", "#a8e05f"] : r.aqi <= 60 ? ["Moderate", "#ffd60a"] : r.aqi <= 80 ? ["Poor", "#ff9f0a"] : ["Very poor", "#ff453a"];
            return { kind: "stat", big: String(r.aqi), sub: lv[0] + " · " + r.city, accent: lv[1] } }
        case "ping": { const r = Feeds.get("ping"); return { kind: "stat", big: err(r) ? "—" : r.ms + " ms", sub: "Internet latency", accent: err(r) ? "" : r.ms < 50 ? "#30d158" : r.ms < 120 ? "#ffd60a" : "#ff453a" } }
        case "quake": { const r = Feeds.get("quake"); return err(r) || !r.length ? { kind: "stat", big: "—", sub: "Earthquakes" } : { kind: "stat", top: "Latest earthquake", big: "M " + (+r[0].mag).toFixed(1), sub: r[0].place, bigSize: 0.7 } }
        case "iss": { const r = Feeds.get("iss"); return err(r) ? { kind: "stat", big: "—", sub: "Space station" } : { kind: "rows", title: "Space station", rows: [{ l: "Position", r: (+r.lat).toFixed(1) + "°, " + (+r.lon).toFixed(1) + "°" }, { l: "Height", r: r.alt + " km" }, { l: "Speed", r: r.vel.toLocaleString(Qt.locale("en_US"), "f", 0) + " km/h" }] } }
        case "clip": { const r = Feeds.get("clip"); return { kind: "list", title: "Clipboard", click: "clip", items: (err(r) ? [] : r).slice(0, +o.n || 4).map(x => ({ a: x.replace(/\s+/g, " "), b: "" })), empty: "Copy something" } }
        case "pomo": { const left = s.end ? Math.max(0, (s.end - Date.now()) / 1000) : s.left !== undefined ? s.left : (+o.min || 25) * 60;
            if (s.end && left <= 0) { s.end = 0; s.left = undefined; Quickshell.execDetached(["notify-send", "-a", "Focus timer", "Time for a break", (+o.min || 25) + " minutes are done."]) }
            return { kind: "stat", big: mmss(left), sub: s.end ? "Focus" : "Focus timer", bar: 1 - left / ((+o.min || 25) * 60), buttons: [[s.end ? "Pause" : "Start", "toggle"], ["Reset", "reset"]] } }
        case "stopwatch": { const t = (s.acc || 0) + (s.from ? Date.now() - s.from : 0); return { kind: "stat", big: mmss(t / 1000) + "." + Math.floor(t % 1000 / 100), sub: "Stopwatch", buttons: [[s.from ? "Stop" : "Start", "toggle"], ["Reset", "reset"]], fast: !!s.from } }
        case "calc": return { kind: "calc", display: s.disp || "0", expr: s.expr || "" };
        case "gpu": { const r = Feeds.get("gpu"); return err(r) ? { kind: "stat", big: "—", sub: "GPU" } : { kind: "stat", big: r.util + "%", sub: r.name + (r.temp ? " · " + r.temp + "°C" : ""), bar: r.util / 100 } }
        case "procs": { const r = Feeds.get("procs"); return err(r) ? { kind: "text", title: "Top processes", text: "…" } : { kind: "rows", title: "Top processes", rows: r.slice(0, +o.n || 5).map(x => ({ l: x.name, r: x.mb + " MB" })) } }
        case "counter": { const today = Qt.formatDate(d, "yyyy-MM-dd"); const n = o.daily && o.day !== today ? 0 : (+o.n || 0); return { kind: "stat", big: String(n), sub: o.label + (o.daily ? " today" : ""), buttons: [["−", "dec"], ["+", "inc"]] } }
        case "dice": return { kind: "stat", big: s.v ? String(s.v) : (+o.sides === 2 ? "Coin" : "🎲"), sub: +o.sides === 2 ? "Heads or tails" : "D" + (+o.sides || 6), buttons: [[+o.sides === 2 ? "Flip" : "Roll", "roll"]], bigSize: s.v ? 1 : 0.6 };
        case "quote": { const q = quotes[(dayOfYear(d) + d.getFullYear()) % quotes.length]; return { kind: "text", text: "“" + q[0] + "”", sub: "— " + q[1], size: 1.15 } }
        case "breathe": return { kind: "breathe" };
        case "wiki": { const r = Feeds.get("wiki", o.lang + "|" + Qt.formatDate(d, "MM/dd")); return err(r) ? { kind: "text", title: "On this day", text: r ? "Offline" : "…" } : { kind: "text", title: "On this day, " + r.year, text: r.text } }
        case "stock": case "macstocks": { const r = Feeds.get("stock", o.symbols); return err(r) ? { kind: "text", title: "Stocks", text: r ? "Offline" : "…" } : { kind: "rows", title: "Stocks", rows: r.map(x => ({ l: x.sym.replace(/\.US$/, ""), r: money(x.price), c: x.ch >= 0 ? "#30d158" : "#ff453a", s: sign(x.ch), pill: true })) } }
        case "uv": { const r = Feeds.get("wx2", o.city); if (err(r)) return { kind: "stat", big: "—", sub: "UV index" }; const u = r.uv;
            return { kind: "stat", big: String(u), sub: (u < 3 ? "Low" : u < 6 ? "Moderate" : u < 8 ? "High" : u < 11 ? "Very high" : "Extreme") + " · UV · " + r.city, accent: u < 3 ? "#30d158" : u < 6 ? "#ffd60a" : u < 8 ? "#ff9f0a" : "#ff453a" } }
        case "wind": { const r = Feeds.get("wx2", o.city); return err(r) ? { kind: "stat", big: "—", sub: "Wind" } : { kind: "stat", big: r.wind + " km/h", sub: compass(r.dir) + " · gusts " + r.gust + " · " + r.city, bigSize: 0.7 } }
        case "flip": return { kind: "flip", digits: hm(d).replace(":", "") + (o.sec ? p2(d.getSeconds()) : "") };
        case "wordclock": { const on = wcOn(d); return { kind: "letters", rows: wcRows, on: on } }
        case "ledclock": return { kind: "led", text: hm(d) };
        case "tearcal": return { kind: "tear" };
        case "rings": { const g = Feeds.get("gpu"); return { kind: "rings", rings: [{ v: Sys.cpu, c: "#ff375f", l: "CPU" }, { v: Sys.ram, c: "#30d158", l: "RAM" }, { v: err(g) ? 0 : g.util / 100, c: "#64d2ff", l: "GPU" }] } }
        case "habit": return { kind: "habit" };
        case "goal": { const a = dateOf(o.from), b = dateOf(o.to); const p = a && b ? Math.max(0, Math.min(1, (d - a) / (b - a + 864e5))) : 0; return { kind: "stat", top: o.label, big: pct(p), sub: b ? Math.max(0, days(d, b)) + " days left" : "", bar: p } }
        case "age": { const b = dateOf(o.birth); const y = b ? (d.getTime() + (Date.now() % 1000) - b) / (365.2425 * 864e5) : 0; return { kind: "stat", big: y.toFixed(8), sub: "years old", fast: true, bigSize: 0.6 } }
        case "ball": return { kind: "stat", big: s.a || "Ask, then tap", sub: "Magic 8-ball", buttons: [["Shake", "shake"]], bigSize: 0.42 };
        case "wotd": { const w = wotd[(dayOfYear(d) * 7) % wotd.length]; return { kind: "text", title: "Word of the day", big: w[0], text: w[1] } }
        case "timetable": return { kind: "timetable" };
        case "macbatt": return { kind: "rings", rings: [{ v: Sys.hasBattery ? Sys.battery : 1, c: "#30d158", l: Sys.hasBattery ? pct(Sys.battery) : "AC", icon: Sys.charging ? "charging" : "battery" }, { v: Sys.cpu, c: "#64d2ff", l: "CPU" }, { v: Sys.ram, c: "#bf5af2", l: "RAM" }, { v: disk, c: "#ff9f0a", l: "Disk" }] };
        case "cpugraph": return { kind: "graph", title: "CPU " + pct(Sys.cpu) + "   RAM " + pct(Sys.ram), series: [{ vals: cpuHist, c: "#64d2ff" }, { vals: ramHist, c: "#bf5af2" }] };
        case "newyear": { const t = (new Date(d.getFullYear() + 1, 0, 1) - d) / 1000; return { kind: "stat", top: "Until " + (d.getFullYear() + 1), big: Math.floor(t / 86400) + "d " + p2(Math.floor(t % 86400 / 3600)) + ":" + p2(Math.floor(t % 3600 / 60)) + ":" + p2(Math.floor(t % 60)), sub: "Happy New Year soon", bigSize: 0.7 } }
        case "lockclock": return { kind: "stat", top: Qt.formatDate(d, "dddd d MMMM"), big: hm(d), bigSize: 1.6, plain: true };
        case "gradclock": return { kind: "stat", big: hm(d), sub: Qt.formatDate(d, "dddd d MMMM"), grad: ({ sunset: ["#ff9a5a", "#ff3d77"], ocean: ["#2af598", "#009efd"], aurora: ["#7f7fd5", "#91eae4"], candy: ["#ff6fd8", "#3813c2"], mono: ["#ffffff", "#8e8e93"] })[o.g] || ["#ff9a5a", "#ff3d77"] };
        case "dayring": { const y = d.getFullYear(), m = d.getMonth(), dp = (d.getHours() * 60 + d.getMinutes()) / 1440;
            return { kind: "rings", rings: [{ v: dp, c: "#ff9f0a", l: "Day" }, { v: (((d.getDay() + 6) % 7) + dp) / 7, c: "#30d158", l: "Week" }, { v: (d.getDate() - 1 + dp) / new Date(y, m + 1, 0).getDate(), c: "#64d2ff", l: "Month" }, { v: (d - new Date(y, 0, 1)) / (new Date(y + 1, 0, 1) - new Date(y, 0, 1)), c: "#bf5af2", l: String(y) }] } }
        case "sunarc": { const r = Feeds.get("sun", o.city); if (err(r)) return { kind: "stat", big: "—", sub: "Sun" };
            const mins = x => { const p = x.split(":"); return +p[0] * 60 + +p[1] }, a = mins(r.rise), b = mins(r.set), n = d.getHours() * 60 + d.getMinutes();
            return { kind: "arc", p: (n - a) / (b - a), left: r.rise, right: r.set, title: r.city, sub: n < a ? "Sunrise in " + dur((a - n) * 60) : n < b ? "Sunset in " + dur((b - n) * 60) : "The sun has set" } }
        case "worldlist": return { kind: "rows", title: "World clock", rows: lines(o.zones).slice(0, 6).map(z => { const t = tzDate(z); return { l: z.split("/").pop().replace(/_/g, " "), r: t ? hm(t) : "--:--", s: t ? (t.getDate() !== d.getDate() ? (t > d ? "Tomorrow" : "Yesterday") : "Today") : "" } }) };
        case "qtoggles": return { kind: "toggles" };
        case "typodate": return { kind: "typo", a: Qt.formatDate(d, "dddd"), b: Qt.formatDate(d, "d MMMM") };
        case "weekend": { const t = new Date(d); t.setHours(+o.hour || 16, 0, 0, 0); const wd = d.getDay(), day = +o.day || 5; t.setDate(d.getDate() + (day - wd + 7) % 7); if (wd === 0 || wd === 6 || wd > day || t < d) return { kind: "stat", big: "It's the weekend!", sub: "Enjoy", bigSize: 0.5 };
            const sec = (t - d) / 1000; return { kind: "stat", top: "Weekend in", big: Math.floor(sec / 86400) + "d " + p2(Math.floor(sec % 86400 / 3600)) + ":" + p2(Math.floor(sec % 3600 / 60)), sub: "", bigSize: 0.8 } }
        case "workday": { const mins = x => { const p = String(x).split(":"); return +p[0] * 60 + (+p[1] || 0) }, a = mins(o.from), b = mins(o.to), n = d.getHours() * 60 + d.getMinutes(), p = Math.max(0, Math.min(1, (n - a) / (b - a)));
            return { kind: "stat", big: n < a ? "Starts " + o.from : n >= b ? "Done for today" : dur((b - n) * 60) + " left", sub: o.from + " – " + o.to, bar: p, bigSize: 0.55 } }
        case "since": { const a = dateOf(o.date); return { kind: "stat", big: a ? String(Math.max(0, days(a, d))) : "—", sub: o.label } }
        case "countlist": return { kind: "rows", title: "Countdowns", rows: lines(o.items.replace(/,/g, "\n")).map(l => { const a = dateOf(l); return a ? { l: l.slice(10).trim(), r: Math.max(0, days(d, a)) + " days", s: Qt.formatDate(a, "d MMM") } : null }).filter(x => x).slice(0, 6) };
        case "player": return { kind: "player", plain: false };
        case "apps": return { kind: "apps", ids: lines(o.apps) };
        case "sticky": return { kind: "sticky", text: o.text, plain: true };
        case "maccal": return { kind: "mcal" };
        case "birthday": { const b = dateOf(o.birth); if (!b) return { kind: "stat", big: "—", sub: "Set a birthday" };
            const t0 = new Date(d.getFullYear(), d.getMonth(), d.getDate()); let nx = new Date(t0.getFullYear(), b.getMonth(), b.getDate()); if (nx < t0) nx = new Date(t0.getFullYear() + 1, b.getMonth(), b.getDate());
            const n = days(t0, nx), age = nx.getFullYear() - b.getFullYear();
            return { kind: "stat", top: o.name, big: n === 0 ? "🎂" : String(n), sub: n === 0 ? "Turns " + age + " today!" : (n === 1 ? "day" : "days") + " until turning " + age } }
        case "focus": return { kind: "stat", top: "Focus", big: o.text, bigSize: 0.42 };
        }
        return { kind: "text", text: type };
    }
    // word clock: which words light up
    readonly property var wcWords: ({ it: [0, 0, 2], is: [0, 3, 2], a: [1, 0, 1], quarter: [1, 2, 7], twenty: [2, 0, 6], mfive: [2, 6, 4], half: [3, 0, 4], mten: [3, 5, 3], to: [3, 9, 2], past: [4, 0, 4],
        "9": [4, 7, 4], "1": [5, 0, 3], "6": [5, 3, 3], "3": [5, 6, 5], "4": [6, 0, 4], "5": [6, 4, 4], "2": [6, 8, 3], "8": [7, 0, 5], "11": [7, 5, 6], "7": [8, 0, 5], "12": [8, 5, 6], "10": [9, 0, 3], oclock: [9, 5, 6] })
    function wcOn(d) {
        const m = Math.floor(d.getMinutes() / 5) * 5; let h = d.getHours() % 12; const w = ["it", "is"];
        const mins = { 5: ["mfive"], 10: ["mten"], 15: ["a", "quarter"], 20: ["twenty"], 25: ["twenty", "mfive"], 30: ["half"] };
        if (m === 0) w.push("oclock"); else if (m <= 30) w.push(...mins[m], "past"); else { w.push(...mins[60 - m], "to"); h++ }
        w.push(String(h % 12 || 12));
        const on = {}; for (const x of w) { const p = wcWords[x]; for (let i = 0; i < p[2]; i++) on[p[0] * 11 + p[1] + i] = true }
        return on;
    }

    // ── buttons ──
    function act(type, o, id, a) {
        const s = stOf(id);
        if (type === "pomo") {
            if (a === "toggle") { if (s.end) { s.left = (s.end - Date.now()) / 1000; s.end = 0 } else { s.end = Date.now() + (s.left !== undefined ? s.left : (+o.min || 25) * 60) * 1000 } }
            else { s.end = 0; s.left = undefined }
        } else if (type === "stopwatch") {
            if (a === "toggle") { if (s.from) { s.acc = (s.acc || 0) + Date.now() - s.from; s.from = 0 } else s.from = Date.now() }
            else { s.acc = 0; s.from = 0 }
        } else if (type === "counter") {
            const today = Qt.formatDate(now, "yyyy-MM-dd"); let n = o.daily && o.day !== today ? 0 : (+o.n || 0);
            n = Math.max(0, n + (a === "inc" ? 1 : -1) * (+o.step || 1));
            Widgets.setStyle(id, "n", n); Widgets.setStyle(id, "day", today);
        } else if (type === "dice") {
            const n = +o.sides || 6; s.v = n === 2 ? (Math.random() < 0.5 ? "Heads" : "Tails") : 1 + Math.floor(Math.random() * n);
        } else if (type === "ball") {
            s.a = ball[Math.floor(Math.random() * ball.length)];
        } else if (type === "clip") {
            Feeds.send("clipset", a, "clipset|");
        } else if (type === "calc") calcKey(s, a);
        poke();
    }
    function calcKey(s, key) {
        let e = s.expr || "";
        if (key === "C") { s.expr = ""; s.disp = "0"; return }
        if (key === "⌫") { e = e.slice(0, -1) }
        else if (key === "=") { const r = Find.calc(e); s.disp = r === null ? "Error" : String(r); s.expr = r === null ? "" : String(r); return }
        else if (key === "()") e += e.split("(").length > e.split(")").length && /[\d)%.]$/.test(e) ? ")" : "(";   // one key: closes what is open
        else e += key;
        s.expr = e; s.disp = e || "0";
    }
    // habit tracker: tick off today (stored with the widget)
    function habitToggle(id, o, name, day) {
        const done = Object.assign({}, o.done || {}), set = (done[name] || []).slice(), i = set.indexOf(day);
        if (i >= 0) set.splice(i, 1); else set.push(day);
        done[name] = set.filter(x => Date.now() - Date.parse(x) < 40 * 864e5);
        Widgets.setStyle(id, "done", done);
    }
}
