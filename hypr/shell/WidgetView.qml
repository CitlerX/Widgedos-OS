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
}
