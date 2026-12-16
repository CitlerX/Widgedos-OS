import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Your own picture (or a folder of pictures as a slideshow), like the Widgdows app's image widget:
// fit, filter (black & white, sepia, blur, dim, vivid), a colour tint and a caption
Item {
    id: w
    property real s: 1
    property Item glass: null
    property var item: ({})
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    implicitWidth: 300 * s; implicitHeight: 220 * s
    readonly property real corner: (item && item.radius !== undefined ? item.radius : 26) * s
    property var pics: []
    property int at: 0
    readonly property string src: item.folder ? (pics.length ? "file://" + pics[at % pics.length] : "") : item.src ? (String(item.src).startsWith("/") ? "file://" + item.src : item.src) : ""
    onItemChanged: if (item.folder) list.running = true
    Process {
        id: list; running: !!w.item.folder
        command: ["sh", "-c", "find \"$1\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) | sort", "sh", String(w.item.folder || "")]
        stdout: StdioCollector { onStreamFinished: w.pics = text.split("\n").filter(x => x) }
    }
    Timer { interval: Math.max(3, +(w.item.every || 10)) * 1000; running: w.pics.length > 1; repeat: true; onTriggered: w.at++ }

    ClippingRectangle {
        id: frame
        anchors.fill: parent; radius: w.corner; color: Qt.rgba(1, 1, 1, 0.08)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
        AnimatedImage {
            id: pic
            anchors.fill: parent; source: w.src; asynchronous: true; playing: true
            fillMode: w.item.fit === "contain" ? Image.PreserveAspectFit : w.item.fit === "stretch" ? Image.Stretch : Image.PreserveAspectCrop
            visible: false
        }
        MultiEffect {
            anchors.fill: pic; source: pic
            readonly property string fl: w.item.filter || ""
            saturation: fl === "bw" || fl === "sepia" ? -1 : fl === "vivid" ? 0.5 : 0
            brightness: fl === "dim" ? -0.35 : 0
            contrast: fl === "vivid" ? 0.15 : 0
            blurEnabled: fl === "blur"; blur: 1; blurMax: 32
            colorization: fl === "sepia" ? 0.45 : (w.item.tintA || 0) / 100
            colorizationColor: fl === "sepia" ? "#a0703c" : (w.item.tint || "#ff3b3b")
        }
        Column {
            anchors.centerIn: parent; spacing: 6 * w.s; visible: !w.src
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: "photos"; font.pixelSize: 40 * w.s }
            Text { text: "Choose a picture in this\nwidget's settings"; horizontalAlignment: Text.AlignHCenter; color: Theme.text; font.family: w.ui; font.pixelSize: 14 * w.s }
        }
        Rectangle {   // caption
            visible: !!w.item.caption
            anchors.bottom: parent.bottom; width: parent.width; height: cap.implicitHeight + 20 * w.s
            gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.6) } }
            Text { id: cap; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12 * w.s; text: w.item.caption || ""; color: "white"; font.family: w.ui; font.pixelSize: 16 * w.s; font.weight: Font.DemiBold }
        }
    }
}
