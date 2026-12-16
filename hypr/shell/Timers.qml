pragma Singleton
import QtQuick
import Quickshell

// Timers for the Pulse Island ("timer 5" in Grove, or the island's own buttons)
Singleton {
    id: t
    property var list: []          // { id, label, total (s), end (ms) }
    property real now: Date.now()
    readonly property var next: list.length ? list.reduce((a, b) => a.end < b.end ? a : b) : null
    signal finished(var timer)
    Timer { interval: 250; running: t.list.length > 0; repeat: true; onTriggered: t.tick() }
    function tick() {
        now = Date.now();
        const done = list.filter(x => x.end <= now);
        if (!done.length) return;
        list = list.filter(x => x.end > now);
        for (const x of done) {
            finished(x);
            Quickshell.execDetached(["sh", "-c", "pw-play /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || paplay /usr/share/sounds/freedesktop/stereo/complete.oga"]);
            Quickshell.execDetached(["notify-send", "-a", "Timer", "-i", "alarm-symbolic", x.label + " is done", "Your " + fmt(x.total) + " timer has finished."]);
        }
    }
    function start(minutes, label) {
        const s = Math.round(minutes * 60);
        list = list.concat([{ id: Date.now(), label: label || fmt(s) + " timer", total: s, end: Date.now() + s * 1000 }]);
        now = Date.now();
    }
    function cancel(id) { list = list.filter(x => x.id !== id) }
    function left(x) { return Math.max(0, Math.ceil((x.end - now) / 1000)) }
    function fmt(sec) {
        const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60;
        const p = n => (n < 10 ? "0" : "") + n;
        return h ? h + ":" + p(m) + ":" + p(s) : m + ":" + p(s);
    }
}
