pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The music player everything shows (Spotify, Firefox, any MPRIS player): the one playing, else the last one
Singleton {
    id: p
    readonly property var list: Mpris.players ? Mpris.players.values : []
    readonly property var active: {
        for (const x of list) if (x.isPlaying) return x;
        return list.length ? list[0] : null;
    }
    readonly property bool playing: !!(active && active.isPlaying)
    readonly property string title: active ? (active.trackTitle || active.identity || "") : ""
    readonly property string artist: active ? (active.trackArtist || "") : ""
    readonly property string art: active ? (active.trackArtUrl || "") : ""
    readonly property real length: active && active.lengthSupported ? active.length : 0
    property real position: 0
    Timer {
        interval: 1000; repeat: true; running: p.playing; triggeredOnStart: true
        onTriggered: if (p.active && p.active.positionSupported) p.position = p.active.position
    }
    function toggle() { if (active) active.togglePlaying() }
    function next() { if (active && active.canGoNext) active.next() }
    function prev() { if (active && active.canGoPrevious) active.previous() }
    function fmt(sec) { sec = Math.max(0, Math.floor(sec)); return Math.floor(sec / 60) + ":" + (sec % 60 < 10 ? "0" : "") + sec % 60 }
}
