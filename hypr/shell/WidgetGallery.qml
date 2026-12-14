import QtQuick
import QtQuick.Layouts

// The widget gallery (edit mode): every widget as a small live preview; click to put it on the desktop
Item {
    id: g
    property real s: 1
    property Item glass: null
    height: 300 * s
    GlassPanel { anchors.fill: parent; radius: 34 * g.s; bezel: 30 * g.s; fill: 0.55; tint: 0.05 }
    MouseArea { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 22 * g.s; spacing: 12 * g.s
        RowLayout {
            Text { text: "Widgets"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 22 * g.s; font.weight: Font.Bold }
            Text { text: "  Click a widget to add it"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 14 * g.s }
            Item { Layout.fillWidth: true }
            Text {
                text: "Reset layout"; color: Theme.accent; font.family: Theme.ui; font.pixelSize: 14 * g.s
                TapHandler { onTapped: Widgets.reset() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true
            orientation: ListView.Horizontal; spacing: 16 * g.s; clip: true
            model: Widgets.kinds
            delegate: Item {
                id: cell
                required property var modelData
                readonly property real k: Math.min(0.5, 190 * g.s / (modelData.h * g.s))
                width: modelData.w * g.s * k; height: ListView.view.height
                Item {
                    width: modelData.w * g.s; height: modelData.h * g.s
                    scale: cell.k * (h.hovered ? 1.06 : 1); transformOrigin: Item.TopLeft
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    WidgetView { type: modelData.type; s: g.s; glass: g.glass; config: ({ id: "", note: "" }); enabled: false }
                }
                Text {
                    anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * g.s
                }
                HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Widgets.add(modelData.type, 0.42, 0.30) }
            }
        }
    }
}
