import QtQuick

// macOS switch
Rectangle {
    id: sw
    property bool checked: false
    signal toggled(bool on)
    width: 40; height: 24; radius: 12
    color: checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.16)
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle {
        width: 20; height: 20; radius: 10; y: 2
        x: sw.checked ? sw.width - width - 2 : 2
        color: "white"
        Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { sw.checked = !sw.checked; sw.toggled(sw.checked) } }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
