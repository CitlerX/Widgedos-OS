import QtQuick

// A round button; filled with the accent when it is on
Item {
    id: b
    property real s: 1
    property string icon: "apps"
    property bool active: false
    signal clicked()
    width: 66 * s; height: width
    scale: tap.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast } }
    Rectangle {
        anchors.fill: parent; radius: width / 2
        color: b.active ? Theme.accent : (hover.hovered ? Theme.hover : Theme.tile)
        Behavior on color { ColorAnimation { duration: Theme.fast } }
    }
    Glyph { anchors.centerIn: parent; name: b.icon; font.pixelSize: 27 * b.s; color: b.active ? "white" : Theme.text }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }
}
