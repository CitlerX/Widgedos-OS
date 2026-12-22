pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live data for the widgets the Widgdows app has (crypto, news, stocks, sun, air, Discord, lyrics, ...).
// The work is done by the app's own feeds.js, run by Node (widgdows-feeds.js). get() is safe in bindings:
// it returns what is known and asks again once the data is older than its refresh time.
Singleton {
    id: f
    property var data: ({})
    property var stamp: ({})
    property var waiting: ({})
    readonly property var seq: ({ n: 0 })      // a plain counter (not a property change, so get() can run in bindings)
    readonly property var ttl: ({ crypto: 45e3, hn: 3e5, reddit: 3e5, github: 3e5, rss: 3e5, fx: 36e5, sun: 36e5, aqi: 6e5, ping: 5e3, quake: 3e5,
        iss: 5e3, gpu: 2e3, procs: 5e3, stock: 3e5, wiki: 216e5, wx2: 6e5, discord: 8e3, clip: 1500, weather: 6e5, lyrics: 864e5 })
    function get(kind, arg) {
        const k = kind + "|" + (arg === undefined ? "" : arg);
        if (Date.now() - (stamp[k] || 0) > (ttl[kind] || 6e4)) { stamp[k] = Date.now(); send(kind, arg, k) }
        return data[k];
    }
    function send(kind, arg, k) {
        if (!proc.running) return;
        const id = ++seq.n; waiting[id] = k;
        proc.write(JSON.stringify({ id: id, kind: kind, arg: arg === undefined ? "" : String(arg) }) + "\n");
    }
    function refresh(kind, arg) { stamp[kind + "|" + (arg || "")] = 0 }
    function setDiscordToken(tok) { send("discord-token", tok, "discord-token|"); for (const k in stamp) if (k.startsWith("discord|")) stamp[k] = 0 }
    Process {
        id: proc
        running: true
        stdinEnabled: true
        command: ["node", "/usr/share/widgdows/feeds/widgdows-feeds.js"]
        stdout: SplitParser {
            onRead: line => {
                let r; try { r = JSON.parse(line) } catch (e) { return }
                const k = f.waiting[r.id]; if (k === undefined) return;
                delete f.waiting[r.id];
                const t = f.ttl[k.split("|")[0]] || 6e4; if (r.data && r.data.error && t > 3e4) f.stamp[k] = Date.now() - t + 3e4;   // no internet just now: try again in 30 s
                const d = Object.assign({}, f.data); d[k] = r.data; f.data = d;
            }
        }
        onRunningChanged: if (!running) again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: { f.waiting = ({}); f.stamp = ({}); proc.running = true } }
}
