import QtQuick
import QtQuick.Effects
import QtQuick.Window

// The one Widgdows glass (redesign/design-direction.md): a quiet tint, a light edge just inside and a
// hairline just outside. With `source` (the frosted wallpaper, on the desktop) it shows that through the
// tint; without it the pane is see-through and Hyprland blurs what is behind it.
// bezel, refraction, tint, dark, fill and pressed are kept so older callers still load; they do nothing.
Item {
    id: g
    property Item source: null
    property real radius: Theme.r.popover
    property color hue: "transparent"            // a widget's own colour, laid over the glass
    property bool shadow: false                  // menus and popovers: 0 10 30 at 28 %
    property real bezel: 0
    property real refraction: 0
    property real tint: 0
    property real dark: 0
    property real fill: 0
    property real pressed: 0
    readonly property color tone: hue.a > 0 ? Qt.tint(Theme.glass, hue) : Theme.glass

    RectangularShadow {
        visible: g.shadow; anchors.fill: parent; radius: g.radius
        offset.y: 10; blur: 30; spread: -4; color: Theme.shadow
    }
    // the frosted wallpaper through the tint (desktop widgets)
    ShaderEffect {
        id: fx
        visible: g.source !== null
        anchors.fill: parent
        property size itemSize: Qt.size(width, height)
        property point origin: Qt.point(0, 0)
        property size screenSize: Qt.size(Window.width > 0 ? Window.width : 1920, Window.height > 0 ? Window.height : 1080)
        property real radius: g.radius
        property color tint: Qt.rgba(g.tone.r, g.tone.g, g.tone.b, Prefs.reduceTransparency ? 0.94 : g.tone.a * 0.7)
        property var srcTex: g.source ? g.source : blank
        fragmentShader: Qt.resolvedUrl("shaders/frost.frag.qsb")
        function place() { const p = fx.mapToItem(null, 0, 0); fx.origin = Qt.point(p.x, p.y) }
        onXChanged: Qt.callLater(place)
        onYChanged: Qt.callLater(place)
        onWidthChanged: Qt.callLater(place)
        Component.onCompleted: Qt.callLater(place)
        Timer { interval: Widgets.dragging ? 16 : 1000; repeat: true; running: g.source !== null && g.visible; onTriggered: fx.place() }
        ShaderEffectSource { id: blank; width: 1; height: 1; visible: false; sourceItem: Rectangle { width: 1; height: 1; color: "black" } }
    }
    Rectangle { visible: g.source === null; anchors.fill: parent; radius: g.radius; color: g.tone }
    Rectangle {   // light edge inside
        anchors.fill: parent; radius: g.radius; color: "transparent"
        border.width: 1; border.color: Theme.edge
    }
    Rectangle {   // hairline outside
        anchors.fill: parent; anchors.margins: -1; radius: g.radius + 1; color: "transparent"
        border.width: 1; border.color: Theme.hairline; opacity: 0.7
    }
}
