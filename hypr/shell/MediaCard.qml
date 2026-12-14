import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Mpris

// What is playing (Spotify, Firefox, any MPRIS player)
Card {
    id: card
    implicitHeight: 168 * s
    readonly property var player: {
        const ps = Mpris.players ? Mpris.players.values : [];
        for (const p of ps) if (p.isPlaying) return p;
        return ps.length ? ps[0] : null;
    }
    ColumnLayout {
        anchors.fill: parent
        spacing: 10 * card.s
        RowLayout {
            spacing: 16 * card.s
            ClippingRectangle {
                implicitWidth: 64 * card.s; implicitHeight: implicitWidth; radius: 14 * card.s
                color: Qt.rgba(1, 1, 1, 0.08)
                Image { anchors.fill: parent; source: card.player ? card.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Glyph { anchors.centerIn: parent; name: "music"; font.pixelSize: 26 * card.s; visible: !card.player || !card.player.trackArtUrl }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2 * card.s
                Text {
                    text: card.player && card.player.trackArtist ? card.player.trackArtist : "Nothing playing"
                    color: Theme.text; font.family: Theme.ui; font.pixelSize: 20 * card.s; font.weight: Font.DemiBold
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
                Text {
                    text: card.player ? (card.player.trackTitle || card.player.identity) : "Play some music"
                    color: Theme.dim; font.family: Theme.ui; font.pixelSize: 16 * card.s
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Glyph {
                name: "prev"; font.pixelSize: 34 * card.s; opacity: card.player && card.player.canGoPrevious ? 1 : 0.35
                TapHandler { onTapped: if (card.player) card.player.previous() }
            }
            Item { Layout.preferredWidth: 30 * card.s }
            Glyph {
                name: card.player && card.player.isPlaying ? "pause" : "play"; font.pixelSize: 40 * card.s
                TapHandler { onTapped: if (card.player) card.player.togglePlaying() }
            }
            Item { Layout.preferredWidth: 30 * card.s }
            Glyph {
                name: "next"; font.pixelSize: 34 * card.s; opacity: card.player && card.player.canGoNext ? 1 : 0.35
                TapHandler { onTapped: if (card.player) card.player.next() }
            }
            Item { Layout.fillWidth: true }
        }
    }
}
