import QtQuick

// A round liquid glass button; turns bright white when it is on
Item {
    id: b
    property real s: 1
    property string icon: "apps"
    property bool active: false
    signal clicked()
    width: 66 * s; height: width
    scale: tap.pressed ? 0.92 : (hover.hovered ? 1.05 : 1)
    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
    GlassPanel {
        anchors.fill: parent; radius: width / 2; bezel: width * 0.36; refraction: 0
        tint: b.active ? 0.92 : 0.14; fill: b.active ? 0.9 : 0.10; pressed: tap.pressed ? 1 : 0
        Behavior on tint { NumberAnimation { duration: 200 } }
        Behavior on fill { NumberAnimation { duration: 200 } }
    }
    Glyph { anchors.centerIn: parent; name: b.icon; font.pixelSize: 27 * b.s; color: b.active ? Theme.onText : Theme.text }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }
}
