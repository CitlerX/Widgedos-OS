import QtQuick

// A macOS-style settings icon: a coloured rounded square with a white symbol
Rectangle {
    property string icon: "cog"
    property color tone: "#8e8e93"
    property real size: 26
    width: size; height: size; radius: size * 0.26
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.lighter(tone, 1.18) }
        GradientStop { position: 1; color: tone }
    }
    Glyph { anchors.centerIn: parent; name: parent.icon; font.pixelSize: parent.size * 0.62; color: "white" }
}
