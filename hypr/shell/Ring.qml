import QtQuick
import QtQuick.Shapes

// A progress ring (batteries, processor, memory)
Item {
    id: r
    property real value: 0.5
    property color color: "white"
    property real thickness: 8
    property string icon: ""
    property string label: ""
    implicitWidth: 72; implicitHeight: 72
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeColor: Qt.rgba(1, 1, 1, 0.16); strokeWidth: r.thickness; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: (r.width - r.thickness) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"; strokeColor: r.color; strokeWidth: r.thickness; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: (r.width - r.thickness) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.max(0.001, Math.min(1, r.value)) }
        }
    }
    Glyph { visible: r.icon !== ""; anchors.centerIn: parent; name: r.icon || "apps"; font.pixelSize: r.width * 0.36 }
    Text { visible: r.label !== "" && r.icon === ""; anchors.centerIn: parent; text: r.label; color: Theme.text; font.family: Theme.ui; font.pixelSize: r.width * 0.24; font.weight: Font.DemiBold }
    Behavior on value { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
}
