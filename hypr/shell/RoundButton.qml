import QtQuick

// A round button with an icon; white when it is on
Rectangle {
    id: b
    property real s: 1
    property string icon: "apps"
    property bool active: false
    signal clicked()
    width: 66 * s; height: width; radius: width / 2
    color: active ? Theme.on : (hover.hovered ? Theme.cardHi : Qt.rgba(1, 1, 1, 0.07))
    border.width: active ? 0 : 1
    border.color: Theme.line
    Behavior on color { ColorAnimation { duration: 160 } }
    Glyph { anchors.centerIn: parent; name: b.icon; font.pixelSize: 28 * b.s; color: b.active ? Theme.onText : Theme.text }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    scale: tap.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    TapHandler { id: tap; onTapped: b.clicked() }
}
