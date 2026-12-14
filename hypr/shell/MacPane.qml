import QtQuick
import QtQuick.Controls

// A settings page: scrolls; optional big header (icon, title, description) like the top of macOS panes
ScrollView {
    id: p
    property string icon: ""
    property color tone: "#8e8e93"
    property string title: ""
    property string description: ""
    default property alias content: col.data
    clip: true
    contentWidth: availableWidth
    Column {
        id: col
        width: p.availableWidth - 48; x: 24
        spacing: 22
        topPadding: 8; bottomPadding: 30
        Column {
            visible: p.description !== ""
            width: parent.width; spacing: 8; bottomPadding: 4
            MacIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: p.icon || "cog"; tone: p.tone; size: 62 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: p.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 21; font.weight: Font.Bold }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: p.description; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 13 }
        }
    }
}
