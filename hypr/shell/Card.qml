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
    readonly property real corner: item && item.radius !== undefined ? item.radius : 34
    default property alias content: inner.data
    GlassPanel { anchors.fill: parent; source: c.glass; radius: Math.min(c.corner * c.s, Math.min(width, height) / 2); bezel: 30 * c.s; refraction: 34 * c.s; hue: Theme.styleHue(c.item, c.hue) }
    Item { id: inner; anchors.fill: parent; anchors.margins: c.pad * c.s }
}
