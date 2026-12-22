import QtQuick

// A liquid glass card on the desktop. `item` carries the widget's own style from the widget editor:
// hue, strength, radius, font, scale.
Item {
    id: c
    property real s: 1
    property Item glass: null          // the frosted wallpaper (set by Desktop)
    property color hue: "transparent" // coloured glass (the widget's default)
    property real pad: 24
    property var item: ({})
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    readonly property real corner: item && item.radius !== undefined ? item.radius : Theme.r.widget
    default property alias content: inner.data
    readonly property string fin: item && item.fin ? item.fin : ""
    readonly property real r: Math.min(c.corner * c.s, Math.min(width, height) / 2)
    readonly property color fg: item && item.ink ? item.ink : fx.fg   // text colour: the theme's, or what a finish (metal, CRT) needs
    GlassPanel { anchors.fill: parent; visible: !fx.replaces; source: c.glass; radius: c.r; bezel: 30 * c.s; refraction: 34 * c.s; hue: Theme.styleHue(c.item, c.hue) }
    Finish { id: fx; anchors.fill: parent; fin: c.fin; radius: c.r; tone: c.item && c.item.hue ? c.item.hue : "#2a2d34" }
    Item { id: inner; anchors.fill: parent; anchors.margins: c.pad * c.s }
}
