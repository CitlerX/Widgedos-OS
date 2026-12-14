import QtQuick

// A rounded glass card
Rectangle {
    property real s: 1
    default property alias content: inner.data
    radius: 30 * s
    color: Theme.card
    border.width: 1
    border.color: Theme.line
    Item { id: inner; anchors.fill: parent; anchors.margins: 22 * parent.s }
}
