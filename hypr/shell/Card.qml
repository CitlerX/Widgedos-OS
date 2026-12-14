import QtQuick

// A liquid glass card on the desktop
Item {
    id: c
    property real s: 1
    property Item glass: null          // the frosted wallpaper (set by Desktop)
    property color hue: "transparent" // coloured glass
    property real pad: 24
    default property alias content: inner.data
    GlassPanel { anchors.fill: parent; source: c.glass; radius: 34 * c.s; bezel: 30 * c.s; refraction: 34 * c.s; hue: c.hue }
    Item { id: inner; anchors.fill: parent; anchors.margins: c.pad * c.s }
}
