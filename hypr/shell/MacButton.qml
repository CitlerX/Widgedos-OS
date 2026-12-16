import QtQuick

// macOS push button
Rectangle {
    id: b
    property string text: ""
    property bool primary: false
    signal clicked()
    implicitWidth: label.implicitWidth + 28; implicitHeight: 26; radius: 7
    color: primary ? Theme.accent : (h.hovered ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.13))
    opacity: tap.pressed ? 0.7 : 1
    Text { id: label; anchors.centerIn: parent; text: b.text; color: "white"; font.family: Theme.ui; font.pixelSize: 13; font.weight: Font.Medium }
    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: b.clicked() }
}
