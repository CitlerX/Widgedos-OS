import QtQuick
import QtQuick.Window

// Liquid glass. With `source` (the frosted wallpaper) it bends the picture behind it at its edges;
// without it, it is a see-through pane that Hyprland blurs.
ShaderEffect {
    id: g
    property Item source: null                     // a texture of the frosted wallpaper covering the whole screen
    property real radius: 30
    property real bezel: 26
    property real refraction: 30
    property real tint: 0.06
    property real dark: 0.22
    property real fill: 0.18
    property real pressed: 0
    property color hue: Theme.glassHue            // coloured glass (Orchard widgets); else the colour theme's
    property real reduce: Prefs.reduceTransparency ? 1 : 0

    // values the shader reads
    property size itemSize: Qt.size(width, height)
    property point origin: Qt.point(0, 0)
    property size screenSize: Qt.size(Window.width > 0 ? Window.width : 1920, Window.height > 0 ? Window.height : 1080)
    property real useSrc: source ? 1 : 0
    property var srcTex: source ? source : blank

    fragmentShader: Qt.resolvedUrl("shaders/glass.frag.qsb")
    blending: true

    function place() { const p = g.mapToItem(null, 0, 0); g.origin = Qt.point(p.x, p.y); }
    onXChanged: Qt.callLater(place)
    onYChanged: Qt.callLater(place)
    onWidthChanged: Qt.callLater(place)
    Component.onCompleted: Qt.callLater(place)
    Timer { interval: Widgets.dragging ? 16 : 1000; repeat: true; running: g.source !== null; onTriggered: g.place() }

    ShaderEffectSource {
        id: blank
        width: 1; height: 1; visible: false
        sourceItem: Rectangle { width: 1; height: 1; color: "black" }
    }
}
