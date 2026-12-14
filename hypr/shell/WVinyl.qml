import QtQuick
import QtQuick.Layouts

// Now playing: a spinning record, the song, a progress bar and buttons
Card {
    id: w
    property var item: ({})
    implicitWidth: 420 * s; implicitHeight: 200 * s
    hue: Theme.hue("music", 0.42); pad: 20
    RowLayout {
        anchors.fill: parent; spacing: 18 * w.s
        Item {
            Layout.preferredWidth: 160 * w.s; Layout.fillHeight: true
            Vinyl { anchors.centerIn: parent; size: 156 * w.s; art: Player.art; spinning: Player.playing }
            Rectangle {   // tone arm
                width: 6 * w.s; height: 74 * w.s; radius: 3 * w.s; color: "#d8d8d8"; antialiasing: true
                x: 142 * w.s; y: -6 * w.s
                transformOrigin: Item.Top
                rotation: Player.playing ? 28 : 8
                Behavior on rotation { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 4 * w.s
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: Player.title || "Nothing playing"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 19 * w.s; font.weight: Font.Bold }
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: Player.artist || "Play something in Spotify"; color: Qt.rgba(1, 1, 1, 0.72); font.family: Theme.ui; font.pixelSize: 15 * w.s }
            Item { Layout.preferredHeight: 6 * w.s }
            Rectangle {
                Layout.fillWidth: true; height: 4 * w.s; radius: 2 * w.s; color: Qt.rgba(1, 1, 1, 0.22)
                Rectangle { height: parent.height; radius: parent.radius; color: "white"; width: Player.length > 0 ? parent.width * Math.min(1, Player.position / Player.length) : 0 }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: Player.fmt(Player.position); color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11 * w.s }
                Item { Layout.fillWidth: true }
                Text { text: Player.length > 0 ? "-" + Player.fmt(Player.length - Player.position) : ""; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11 * w.s }
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter; spacing: 26 * w.s
                Glyph { name: "prev"; font.pixelSize: 28 * w.s; TapHandler { onTapped: Player.prev() } }
                Glyph { name: Player.playing ? "pause" : "play"; font.pixelSize: 36 * w.s; TapHandler { onTapped: Player.toggle() } }
                Glyph { name: "next"; font.pixelSize: 28 * w.s; TapHandler { onTapped: Player.next() } }
            }
        }
    }
}
