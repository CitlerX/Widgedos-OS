import QtQuick

// A rounded group of settings rows (an "inset list" like in macOS System Settings)
Column {
    id: g
    property string title: ""
    property string footer: ""
    default property alias rows: box.data
    width: parent ? parent.width : 600
    spacing: 6
    Text { visible: g.title !== ""; leftPadding: 10; text: g.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13; font.weight: Font.DemiBold }
    Rectangle {
        width: parent.width; height: box.implicitHeight; radius: 12
        color: Qt.rgba(1, 1, 1, 0.055)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.06)
        Column { id: box; width: parent.width }
    }
    Text { visible: g.footer !== ""; width: parent.width; leftPadding: 10; rightPadding: 10; wrapMode: Text.WordWrap; text: g.footer; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 }
}
