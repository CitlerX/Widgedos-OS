import QtQuick
import QtQuick.Layouts

// Timers: start one with a tap; running ones count down here and in the Pulse Island
Card {
    id: w
    property var item: ({})
    implicitWidth: 300 * s; implicitHeight: 170 * s
    hue: Theme.hue("timer", 0.40); pad: 18
    ColumnLayout {
        anchors.fill: parent; spacing: 8 * w.s
        RowLayout {
            Glyph { name: "timer"; font.pixelSize: 20 * w.s; color: "#ff9f0a" }
            Text { text: Timers.next ? Timers.fmt(Timers.left(Timers.next)) : "Timers"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 22 * w.s; font.weight: Font.Bold; font.features: { "tnum": 1 } }
            Item { Layout.fillWidth: true }
            Glyph { visible: !!Timers.next; name: "close"; font.pixelSize: 20 * w.s; color: Theme.dim; TapHandler { onTapped: Timers.cancel(Timers.next.id) } }
        }
        Text { visible: Timers.list.length > 1; text: (Timers.list.length - 1) + " more running"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 13 * w.s }
        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true; spacing: 8 * w.s
            Repeater {
                model: [1, 5, 10, 25]
                Rectangle {
                    required property int modelData
                    Layout.fillWidth: true; implicitHeight: 40 * w.s; radius: height / 2
                    color: h.hovered ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(1, 1, 1, 0.16)
                    Text { anchors.centerIn: parent; text: modelData + " min"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * w.s; font.weight: Font.DemiBold }
                    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Timers.start(modelData) }
                }
            }
        }
    }
}
