import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Photos from ~/Pictures, a new one every 15 seconds
Item {
    id: w
    property real s: 1
    property Item glass: null
    property var item: ({})
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    implicitWidth: (item.wide ? 352 : 320) * s; implicitHeight: (item.wide ? 170 : 240) * s
    property var pics: []
    property int at: 0
    Process {
        id: find; running: true
        command: ["sh", "-c", "find \"$HOME/Pictures\" -maxdepth 3 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) ! -path '*/Screenshots/*' 2>/dev/null | shuf -n 200 | grep . || ls -1 /usr/share/widgdows/wallpapers/photos/*.jpg 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: w.pics = text.split("\n").filter(x => x) }
    }
    property bool showA: true
    property string srcA: ""
    property string srcB: ""
    onPicsChanged: { at = 0; srcA = pics.length ? Walls.url(pics[0]) : ""; showA = true }
    Timer {
        interval: 15000; repeat: true; running: w.pics.length > 1
        onTriggered: {
            w.at = (w.at + 1) % w.pics.length;
            if (w.showA) w.srcB = Walls.url(w.pics[w.at]); else w.srcA = Walls.url(w.pics[w.at]);
            w.showA = !w.showA;
        }
    }
    Timer { interval: 600000; repeat: true; running: true; onTriggered: find.running = true }
    GlassPanel { anchors.fill: parent; source: w.glass; radius: (w.item && w.item.radius !== undefined ? w.item.radius : Theme.r.widget) * w.s; bezel: 26 * w.s; refraction: 26 * w.s; hue: Theme.styleHue(w.item, Theme.hue("photos", 0.4)) }
    ClippingRectangle {
        anchors.fill: parent; anchors.margins: 7 * w.s; radius: Math.max(0, (w.item && w.item.radius !== undefined ? w.item.radius : Theme.r.widget) - 6) * w.s; color: "transparent"
        visible: w.pics.length > 0
        // two pictures that cross-fade
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 640; source: w.srcB }
        Image {
            anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 640; source: w.srcA
            opacity: w.showA ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 1200 } }
        }
    }
    Column {
        anchors.centerIn: parent; spacing: 6 * w.s; visible: w.pics.length === 0
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: "photos"; font.pixelSize: 44 * w.s }
        Text { text: "Put photos in Pictures"; color: Theme.text; font.family: w.ui; font.pixelSize: 15 * w.s }
    }
}
