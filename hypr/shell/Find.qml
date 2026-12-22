pragma Singleton
import QtQuick
import Quickshell

// Grove search: forgiving matching. It also finds apps when you typed with the wrong keyboard layout
// (Danish keys on an English layout or the other way round) or made a small typo.
Singleton {
    readonly property var usToDk: ({ ";": "æ", "'": "ø", "[": "å", "-": "+", "/": "-", "=": "´" })
    readonly property var dkToUs: ({ "æ": ";", "ø": "'", "å": "[", "+": "-", "´": "=" })
    readonly property var yz: ({ "y": "z", "z": "y" })
    function swap(q, map) { let o = ""; for (const c of q) o += map[c] !== undefined ? map[c] : c; return o }
    function variants(q) {
        q = q.toLowerCase().trim();
        const v = [q, swap(q, usToDk), swap(q, dkToUs), swap(q, yz)];
        return v.filter((x, i) => x && v.indexOf(x) === i);
    }
    // edit distance with swaps (Damerau), stops early above 2
    function dist(a, b) {
        const m = a.length, n = b.length;
        if (Math.abs(m - n) > 2) return 3;
        const d = [];
        for (let i = 0; i <= m; i++) { d.push([i]); }
        for (let j = 1; j <= n; j++) d[0][j] = j;
        for (let i = 1; i <= m; i++) for (let j = 1; j <= n; j++) {
            const c = a[i - 1] === b[j - 1] ? 0 : 1;
            d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + c);
            if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1);
        }
        return d[m][n];
    }
    function scoreText(q, text) {
        text = String(text || "").toLowerCase();
        if (!text) return 0;
        if (text === q) return 120;
        if (text.startsWith(q)) return 100 - Math.min(20, text.length - q.length);
        const words = text.split(/[\s\-_.]+/);
        if (words.some(w => w.startsWith(q))) return 80;
        if (text.indexOf(q) >= 0) return 60;
        if (q.length >= 3 && words.some(w => dist(q, w.slice(0, q.length)) <= (q.length >= 6 ? 2 : 1))) return 45;
        let i = 0, gaps = 0, last = -1;   // letters in order
        for (let k = 0; k < text.length && i < q.length; k++) if (text[k] === q[i]) { if (last >= 0 && k - last > 1) gaps++; last = k; i++ }
        return i === q.length ? Math.max(5, 30 - gaps * 4) : 0;
    }
    function score(q, e) {
        let best = 0;
        for (const v of variants(q)) {
            best = Math.max(best, scoreText(v, e.name), scoreText(v, e.genericName) * 0.7,
                (e.keywords || []).reduce((m, k) => Math.max(m, scoreText(v, k) * 0.6), 0),
                scoreText(v, e.id) * 0.5);
        }
        return best;
    }
    function search(q, entries) {
        if (!q.trim()) return [];
        return entries.map(e => ({ e: e, s: score(q, e) })).filter(x => x.s > 0).sort((a, b) => b.s - a.s).slice(0, 12).map(x => x.e);
    }
    // "12*(3+4)" -> 84
    function calc(q) {
        const t = q.replace(/,/g, ".").replace(/\s/g, "").replace(/x/gi, "*").replace(/(\d*\.?\d+)%(?![\d(.])/g, "($1/100)").replace(/\)%(?![\d(.])/g, ")/100");   // 50% is a half, 7%3 the remainder
        if (!/^[-+*/%().\d^]+$/.test(t) || !/\d/.test(t) || !/[-+*/%^]/.test(t)) return null;
        try { const r = Function("return (" + t.replace(/\^/g, "**") + ")")(); return isFinite(r) ? +r.toFixed(10) : null } catch (e) { return null }
    }
    // "timer 5" / "timer 1h" / "timer 90s"
    function timer(q) {
        const m = q.trim().toLowerCase().match(/^(timer|nedtælling|countdown)\s+(\d+(?:[.,]\d+)?)\s*(s|sek|m|min|h|t)?$/);
        if (!m) return null;
        const n = parseFloat(m[2].replace(",", ".")), u = m[3] || "m";
        return u.startsWith("s") ? n / 60 : (u === "h" || u === "t") ? n * 60 : n;
    }
    readonly property var folders: [
        { name: "Internet", icon: "web", tone: "#0a84ff", cats: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging"] },
        { name: "Games", icon: "games", tone: "#ff375f", cats: ["Game"] },
        { name: "Music & Video", icon: "media", tone: "#ff9f0a", cats: ["AudioVideo", "Audio", "Video", "Music", "Player"] },
        { name: "Development", icon: "dev", tone: "#5e5ce6", cats: ["Development", "IDE"] },
        { name: "Graphics", icon: "graphics", tone: "#bf5af2", cats: ["Graphics", "Photography"] },
        { name: "Office", icon: "office", tone: "#30d158", cats: ["Office"] },
        { name: "System", icon: "cog", tone: "#8e8e93", cats: ["System", "Settings", "Monitor", "PackageManager", "HardwareSettings"] },
        { name: "Utilities", icon: "tools", tone: "#64d2ff", cats: ["Utility", "Accessories", "FileManager", "TerminalEmulator", "FileTools", "Core"] }
    ]
    function folderOf(e) {
        const c = e.categories || [];
        for (const f of folders) if (f.cats.some(x => c.indexOf(x) >= 0)) return f.name;
        return "Other";
    }
}
