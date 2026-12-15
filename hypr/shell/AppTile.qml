import QtQuick
import Quickshell
import Quickshell.Widgets

// An app in Grove: icon and name; right click opens the app menu (pin to taskbar / Start)
Item {
    id: t
    property var entry: null
    property real s: 1
    property bool selected: false
    signal launched()
    signal menu(real x, real y)
    width: 96 * s; height: 104 * s
    readonly property bool pinned: !!entry && Prefs.pinned.indexOf(entry.id) >= 0
    Rectangle { anchors.fill: parent; radius: 18 * t.s; color: Qt.rgba(1, 1, 1, t.selected ? 0.16 : (h.hovered ? 0.09 : 0)) }
    IconImage {
        anchors.horizontalCenter: parent.horizontalCenter; y: 12 * t.s
        width: 54 * t.s; height: width; asynchronous: true
        source: t.entry ? Quickshell.iconPath(t.entry.icon, "application-x-executable") : ""
        scale: tap.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter; y: 72 * t.s
        width: parent.width - 8 * t.s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
        text: t.entry ? t.entry.name : ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 12.5 * t.s
    }
    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: t.launched() }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: (p, button) => t.menu(p.position.x, p.position.y)
    }
}
