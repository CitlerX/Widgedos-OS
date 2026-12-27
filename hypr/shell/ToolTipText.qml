import QtQuick

// A small label above whatever it is put in (used for hover hints)
Rectangle {
    property alias text: t.text
    anchors.bottom: parent.top; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
    width: t.implicitWidth + 12; height: 20; radius: 5; z: 10
    color: Qt.rgba(0.1, 0.1, 0.1, 0.92)
    Text { id: t; anchors.centerIn: parent; color: Theme.text; font.family: Theme.ui; font.pixelSize: 11 }
}
