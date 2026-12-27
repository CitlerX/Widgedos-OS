import QtQuick

// macOS slider (0..1)
Item {
    id: sl
    property real value: 0.5
    signal moved(real v)
    implicitWidth: 220; implicitHeight: 22
    Rectangle { id: track; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.16) }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(5, sl.value * parent.width); height: 5; radius: 2.5; color: Theme.accent }
    Rectangle {
        width: 20; height: 20; radius: 10; color: "white"
        anchors.verticalCenter: parent.verticalCenter
        x: sl.value * (sl.width - width)
        border.width: 0.5; border.color: Qt.rgba(0, 0, 0, 0.25)
    }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        function set(mx) { sl.value = Math.max(0, Math.min(1, mx / width)); sl.moved(sl.value) }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x) }
    }
}
