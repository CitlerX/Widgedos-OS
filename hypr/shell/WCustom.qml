import QtQuick
import Quickshell

// Your own widget, like the app's Custom widget: HTML with a <style> block and {{tokens}}.
// Drawn with Qt's rich text: tags, classes, colours, sizes, fonts, tables and pictures work; flex/grid layouts and animations do not.
// The app's container units (cqmin, cqh, cqw) are turned into pixels of this widget. Tokens:
// {{time}} {{hour}} {{min}} {{sec}} {{ampm}} {{date}} {{weekday}} {{month}} {{year}} {{cpu}} {{ram}} {{disk}} {{bat}} {{batstate}} {{charging}}
// {{title}} {{artist}} {{volume}} {{label}} {{days}} (days until the date) {{since}} (days since the date) {{week}} {{city}} {{temp}}
// {{bar:cpu}} draws a bar, {{ring:bat}} a big percentage (any number token works after the colon)
Card {
    id: w
    implicitWidth: 260 * s; implicitHeight: 150 * s
    hue: Theme.hue("system", 0.32); pad: 16
    readonly property string tpl: item.html || "<style>b{font-size:34cqmin}</style><b>{{hour}}:{{min}}</b><br><small>{{weekday}} · CPU {{cpu}}%</small>"
    readonly property string out: {
        const d = AppKit.now, p = AppKit.p2, t = item.date ? AppKit.dateOf(item.date) : null;
        const e = x => String(x).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");   // text from outside (songs, names) must not become markup
        const v = { time: AppKit.hm(d), hour: Prefs.clock24 ? p(d.getHours()) : (d.getHours() % 12) || 12, min: p(d.getMinutes()), sec: p(d.getSeconds()), ampm: Prefs.clock24 ? "" : (d.getHours() < 12 ? "AM" : "PM"),
            date: Qt.formatDate(d, "d MMMM"), weekday: Qt.formatDate(d, "dddd"),
            month: Qt.formatDate(d, "MMMM"), year: d.getFullYear(), cpu: Math.round(Sys.cpu * 100), ram: Math.round(Sys.ram * 100), disk: Math.round(AppKit.disk * 100),
            bat: Math.round(Sys.battery * 100), batstate: !Sys.hasBattery ? "No battery" : Sys.charging ? "Charging" : "On battery", charging: Sys.charging ? "⚡" : "",
            title: e(Player.title), artist: e(Player.artist), volume: Math.round(AppKit.volume * 100),
            label: e(item.label || ""), days: t ? Math.max(0, AppKit.days(d, t)) : "", since: t ? Math.max(0, AppKit.days(t, d)) : "", week: AppKit.week(d),
            city: e(Weather.city), temp: Weather.ok ? Weather.temp + "°" : "" };
        const cw = Math.max(1, inner.width), ch = Math.max(1, inner.height), acc = String(Theme.accent);
        const bar = n => { const x = Math.max(0, Math.min(100, +n || 0)); return "<table width=\"80%\" align=\"center\" cellspacing=\"0\" cellpadding=\"0\" style=\"margin-top:4px\"><tr>"
            + (x > 0 ? "<td width=\"" + x + "%\" bgcolor=\"" + acc + "\" style=\"font-size:" + Math.max(3, ch * 0.05) + "px\">&nbsp;</td>" : "")
            + (x < 100 ? "<td bgcolor=\"#4dffffff\" style=\"font-size:" + Math.max(3, ch * 0.05) + "px\">&nbsp;</td>" : "") + "</tr></table>" };
        return tpl
            .replace(/\{\{(\w+)(?::(\w+))?\}\}/g, (m, k, a) => k === "bar" ? bar(v[a]) : k === "ring" ? "<b style=\"color:" + acc + "\">" + (v[a] !== undefined ? v[a] : 0) + "%</b>" : v[k] !== undefined ? String(v[k]) : m)
            .replace(/(-?\d*\.?\d+)(cqmin|cqmax|cqh|cqw|vmin|vmax|vh|vw)\b/g, (m, n, u) => {
                const b = u.endsWith("min") ? Math.min(cw, ch) : u.endsWith("max") ? Math.max(cw, ch) : u.endsWith("h") ? ch : cw;
                return (+n * b / 100).toFixed(1) + "px" })
            .replace(/src=(["'])\//g, "src=$1file:///");
    }
    Text {
        id: inner
        anchors.fill: parent; clip: true   // HTML taller than the widget stays inside the glass
        textFormat: Text.RichText; wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        text: w.out; color: w.fg; font.family: w.ui; font.pixelSize: 30 * w.s
    }
}
