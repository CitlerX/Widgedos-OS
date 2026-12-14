import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// World clock: the time in other cities (time zones like Asia/Tokyo)
Card {
    id: w
    implicitWidth: 300 * s; implicitHeight: 170 * s
    hue: Theme.hue("clock", 0.36); pad: 18
    readonly property var zones: String(item.zones || "Europe/London,America/New_York,Asia/Tokyo").split(",").map(z => z.trim()).filter(z => z).slice(0, 4)
    property var times: ({})
    Process {
        id: q; running: true
        command: ["sh", "-c", "for z in \"$@\"; do printf '%s %s\\n' \"$z\" \"$(TZ=\"$z\" date +'%H:%M %a %z')\"; done", "sh"].concat(w.zones)
        stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.split("\n")) { const p = l.split(" "); if (p.length >= 4) o[p[0]] = { t: p[1], d: p[2] } } w.times = o } }
    }
    onZonesChanged: q.running = true
    Timer { interval: 15000; running: true; repeat: true; onTriggered: q.running = true }
    ColumnLayout {
        anchors.fill: parent; spacing: 4 * w.s
        Repeater {
            model: w.zones
            RowLayout {
                required property string modelData
                Layout.fillWidth: true; Layout.fillHeight: true
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.split("/").pop().replace(/_/g, " "); color: Theme.text; font.family: w.ui; font.pixelSize: 15 * w.s; font.weight: Font.DemiBold }
                Text { text: w.times[modelData] ? w.times[modelData].d : ""; color: Theme.dim; font.family: w.ui; font.pixelSize: 12 * w.s }
                Text { text: w.times[modelData] ? w.times[modelData].t : "--:--"; color: Theme.text; font.family: w.ui; font.pixelSize: 20 * w.s; font.weight: Font.Light; font.features: { "tnum": 1 } }
            }
        }
    }
}
