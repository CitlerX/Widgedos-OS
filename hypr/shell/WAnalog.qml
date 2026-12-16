import QtQuick
import Quickshell

// A round glass clock with hands
Item {
    id: w
    property real s: 1
    property Item glass: null
    property var item: ({})
    readonly property color fg: Theme.inkOf(item, Theme.text)
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    implicitWidth: 200 * s; implicitHeight: 200 * s
    // with software rendering (virtual machines) a ticking second hand redraws the desktop every second
    // (the shell idled at 15-30% of a core in VMware): there it shows hours and minutes only
    readonly property bool soft: Quickshell.env("LIBGL_ALWAYS_SOFTWARE") === "1"
    SystemClock { id: clock; precision: w.soft ? SystemClock.Minutes : SystemClock.Seconds }
    readonly property real hh: clock.hours % 12 + clock.minutes / 60
    readonly property string fin: item && item.fin ? item.fin : ""
    GlassPanel { anchors.fill: parent; visible: !fx.replaces; source: w.glass; radius: width / 2; bezel: 34 * w.s; refraction: 30 * w.s; hue: Theme.styleHue(w.item, Theme.hue("clock", 0.38)) }
    Finish { id: fx; anchors.fill: parent; fin: w.fin; radius: width / 2; tone: w.item && w.item.hue ? w.item.hue : "#2a2d34" }
    Repeater {
        model: 12
        Rectangle {
            required property int index
            x: w.width / 2 - width / 2; y: w.height * 0.09
            width: (index % 3 ? 2 : 4) * w.s; height: (index % 3 ? 9 : 14) * w.s; radius: width / 2
            color: index % 3 ? Qt.rgba(w.fg.r, w.fg.g, w.fg.b, 0.55) : w.fg; antialiasing: true
            transform: Rotation { origin.x: width / 2; origin.y: w.height * 0.41; angle: index * 30 }
        }
    }
    component Hand: Rectangle {
        property real turn: 0
        property real len: 0.3
        x: w.width / 2 - width / 2; y: w.height / 2 - w.height * len
        height: w.height * len + 10 * w.s; radius: width / 2; antialiasing: true
        transform: Rotation { origin.x: width / 2; origin.y: w.height * len; angle: turn }
    }
    Hand { width: 7 * w.s; len: 0.24; color: w.fg; turn: w.hh * 30 }
    Hand { width: 5 * w.s; len: 0.34; color: w.fg; turn: clock.minutes * 6 + clock.seconds * 0.1 }
    Hand { visible: !w.soft; width: 2 * w.s; len: 0.38; color: "#ff9f0a"; turn: clock.seconds * 6 }
    Rectangle { anchors.centerIn: parent; width: 10 * w.s; height: width; radius: width / 2; color: "#ff9f0a" }
}
