import QtQuick

// Shows one widget by its type (used on the desktop and in the gallery)
Loader {
    id: v
    property string type: "clock"
    property real s: 1
    property Item glass: null
    property var config: ({})          // { id, note } handed to the widget as `item`
    source: Qt.resolvedUrl(Widgets.kind(type).app ? "WApp.qml" : "W" + type.charAt(0).toUpperCase() + type.slice(1) + ".qml")
    Binding { target: v.item; property: "s"; value: v.s; when: v.status === Loader.Ready }
    Binding { target: v.item; property: "glass"; value: v.glass; when: v.status === Loader.Ready }
    Binding { target: v.item; property: "item"; value: v.config; when: v.status === Loader.Ready }
    // widgets that don't draw a Card (dot clock, weather, photos, greeting, picture) still get the editor's
    // colour and finish: a tint and the finish behind them, or on top for the finishes that only add a sheen
    readonly property bool bare: v.status === Loader.Ready && v.item.fin === undefined
    readonly property real r: Math.min((v.config && v.config.radius !== undefined ? v.config.radius : 30) * v.s, Math.min(width, height) / 2)
    Rectangle {
        z: -1; anchors.fill: parent; radius: v.r; visible: v.bare && v.type !== "photos" && !!(v.config && v.config.hue)
        color: Theme.styleHue(v.config, "transparent")
    }
    Finish {
        z: replaces ? -1 : 1; anchors.fill: parent; radius: v.r
        fin: v.bare && v.config && v.config.fin ? v.config.fin : ""
        tone: v.config && v.config.hue ? v.config.hue : "#2a2d34"
    }
}
