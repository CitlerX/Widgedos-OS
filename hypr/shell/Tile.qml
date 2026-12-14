import QtQuick
import QtQuick.Layouts

// A Controls tile: round icon that lights up when on, title and state; the arrow opens the full settings
Rectangle {
    id: t
    property real s: 1
    property string icon: "wifi"
    property string title: ""
    property string detail: ""
    property bool lit: false
    property bool wide: true
    signal toggled()
    signal more()
    implicitHeight: 64 * s
    radius: 20 * s
    color: Qt.rgba(1, 1, 1, h.hovered ? 0.14 : 0.09)
    border.width: 1; border.color: Theme.line
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 10 * t.s; anchors.rightMargin: 12 * t.s; spacing: 10 * t.s
        Rectangle {
            Layout.preferredWidth: 42 * t.s; Layout.preferredHeight: 42 * t.s; radius: width / 2
            color: t.lit ? Theme.accent : Qt.rgba(1, 1, 1, 0.14)
            Behavior on color { ColorAnimation { duration: 160 } }
            Glyph { anchors.centerIn: parent; name: t.icon; font.pixelSize: 21 * t.s; color: "white" }
        }
        Column {
            visible: t.wide
            Layout.fillWidth: true
            Text { width: parent.width; elide: Text.ElideRight; text: t.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * t.s; font.weight: Font.DemiBold }
            Text { width: parent.width; elide: Text.ElideRight; text: t.detail; visible: text !== ""; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * t.s }
        }
        Glyph { visible: t.wide; name: "chevronR"; font.pixelSize: 18 * t.s; color: Theme.dim }
    }
    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    // the round icon switches it on and off; the rest of a wide tile opens its settings
    TapHandler { onTapped: p => { if (!t.wide || p.position.x < 58 * t.s) t.toggled(); else t.more() } }
}
