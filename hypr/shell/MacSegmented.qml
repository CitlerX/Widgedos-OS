import QtQuick

// macOS segmented control
Rectangle {
    id: seg
    property var options: []        // labels
    property int current: 0
    signal picked(int index)
    implicitWidth: row.implicitWidth + 4; implicitHeight: 26; radius: 7
    color: Qt.rgba(1, 1, 1, 0.10)
    Row {
        id: row; anchors.centerIn: parent
        Repeater {
            model: seg.options
            Rectangle {
                required property var modelData
                required property int index
                width: Math.max(70, t.implicitWidth + 24); height: 22; radius: 6
                color: seg.current === index ? Qt.rgba(1, 1, 1, 0.26) : "transparent"
                Text { id: t; anchors.centerIn: parent; text: modelData; color: "white"; font.family: Theme.ui; font.pixelSize: 13 }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { seg.current = index; seg.picked(index) } }
            }
        }
    }
}
