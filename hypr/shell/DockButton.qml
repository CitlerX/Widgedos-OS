import QtQuick

// One icon in the dock; grows a little under the mouse
Item {
    id: b
    property real s: 1
    property string icon: "apps"
    property string tip: ""
    signal clicked()
    width: 58 * s; height: 58 * s
    Rectangle {
        anchors.centerIn: parent
        width: parent.width; height: width; radius: width / 2
        color: hover.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Glyph {
        anchors.centerIn: parent; name: b.icon; font.pixelSize: 30 * b.s
        scale: tap.pressed ? 0.85 : (hover.hovered ? 1.15 : 1)
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }
}
