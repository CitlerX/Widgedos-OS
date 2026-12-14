import QtQuick
import Quickshell

// Your own widget, like the app's Custom widget: write text with {{tokens}} and simple HTML
// (<b>, <i>, <br>, <small>, <big>, <font color=…>, <span style="font-size:30px">). Tokens:
// {{time}} {{hour}} {{min}} {{sec}} {{date}} {{weekday}} {{month}} {{year}} {{cpu}} {{ram}} {{disk}} {{bat}} {{charging}}
// {{title}} {{artist}} {{volume}} {{label}} {{days}} (days until the date) {{since}} (days since the date) {{week}} {{city}} {{temp}}
Card {
    id: w
    implicitWidth: 260 * s; implicitHeight: 150 * s
    hue: Theme.hue("system", 0.32); pad: 16
    readonly property string tpl: item.html || "<b>{{hour}}:{{min}}</b><br><small>{{weekday}} · CPU {{cpu}}%</small>"
    readonly property string out: {
        const d = AppKit.now, p = AppKit.p2, t = item.date ? AppKit.dateOf(item.date) : null;
        const v = { time: AppKit.hm(d), hour: p(d.getHours()), min: p(d.getMinutes()), sec: p(d.getSeconds()), date: Qt.formatDate(d, "d MMMM"), weekday: Qt.formatDate(d, "dddd"),
            month: Qt.formatDate(d, "MMMM"), year: d.getFullYear(), cpu: Math.round(Sys.cpu * 100), ram: Math.round(Sys.ram * 100), disk: Math.round(AppKit.disk * 100),
            bat: Math.round(Sys.battery * 100), charging: Sys.charging ? "⚡" : "", title: Player.title, artist: Player.artist, volume: Math.round(AppKit.volume * 100),
            label: item.label || "", days: t ? Math.max(0, AppKit.days(d, t)) : "", since: t ? Math.max(0, AppKit.days(t, d)) : "", week: AppKit.week(d),
            city: Weather.city, temp: Weather.ok ? Weather.temp + "°" : "" };
        return tpl.replace(/\{\{(\w+)(?::\w+)?\}\}/g, (m, k) => v[k] !== undefined ? String(v[k]) : m);
    }
    Text {
        anchors.fill: parent
        textFormat: Text.RichText; wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        text: w.out; color: w.fg; font.family: w.ui; font.pixelSize: 30 * w.s
    }
}
