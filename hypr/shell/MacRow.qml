import QtQuick
import QtQuick.Layouts

// One row in a settings group: icon, title (and subtitle) on the left, controls on the right
Item {
    id: r
    property string title: ""
    property string subtitle: ""
    property string icon: ""
    property color tone: "#8e8e93"
    property bool divider: true
    property bool clickable: false
    signal clicked()
    default property alias trailing: right.data
    width: parent ? parent.width : 600
    height: subtitle ? 56 : 44
    Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 11; color: Qt.rgba(1, 1, 1, 0.05); visible: r.clickable && h.hovered }
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
        spacing: 10
        MacIcon { visible: r.icon !== ""; icon: r.icon || "cog"; tone: r.tone; size: 24 }
        Column {
            Layout.fillWidth: true
            Text { text: r.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14; elide: Text.ElideRight; width: parent.width }
            Text { visible: r.subtitle !== ""; text: r.subtitle; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width }
        }
        Row { id: right; spacing: 8; Layout.alignment: Qt.AlignVCenter }
    }
    Rectangle { visible: r.divider; anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: r.icon ? 46 : 12; anchors.rightMargin: 12; height: 1; color: Qt.rgba(1, 1, 1, 0.07) }
    HoverHandler { id: h; enabled: r.clickable; cursorShape: Qt.PointingHandCursor }
    TapHandler { enabled: r.clickable; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: r.clicked() }
}
