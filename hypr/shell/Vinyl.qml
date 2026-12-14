import QtQuick
import Quickshell.Widgets

// A spinning record with the album art as its label
Item {
    id: v
    property string art: ""
    property bool spinning: false
    property real size: 160
    width: size; height: size
    Item {
        id: disc
        anchors.fill: parent
        Rectangle { anchors.fill: parent; radius: width / 2; color: "#111" ; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12) }
        Repeater {   // grooves
            model: 7
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: v.size * (0.92 - index * 0.06); height: width; radius: width / 2
                color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.05 + (index % 2) * 0.03)
            }
        }
        Rectangle {   // the shine that makes the turning visible
            anchors.fill: parent; radius: width / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.30; color: "transparent" }
                GradientStop { position: 0.50; color: Qt.rgba(1, 1, 1, 0.10) }
                GradientStop { position: 0.70; color: "transparent" }
            }
        }
        ClippingRectangle {
            anchors.centerIn: parent; width: v.size * 0.40; height: width; radius: width / 2
            color: "#ff5e3a"
            Image { anchors.fill: parent; source: v.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 256 }
        }
        Rectangle { anchors.centerIn: parent; width: v.size * 0.05; height: width; radius: width / 2; color: "#0c0c0c" }
        RotationAnimator on rotation { from: 0; to: 360; duration: 4000; loops: Animation.Infinite; running: v.spinning; alwaysRunToEnd: false }
    }
}
