pragma Singleton
import QtQuick
import Quickshell

// Widgdows OS look: black glass cards, white text, dot-matrix numbers
Singleton {
    readonly property color card: Qt.rgba(0.06, 0.06, 0.06, 0.58)
    readonly property color cardHi: Qt.rgba(0.14, 0.14, 0.14, 0.72)
    readonly property color line: Qt.rgba(1, 1, 1, 0.11)
    readonly property color text: "#f4f4f4"
    readonly property color dim: Qt.rgba(1, 1, 1, 0.55)
    readonly property color on: "#f4f4f4"
    readonly property color onText: "#0c0c0c"
    readonly property string dots: "Doto"
    readonly property string ui: "Inter"
    readonly property string icons: "Symbols Nerd Font"

    // Material Design icon code points (in Symbols Nerd Font)
    readonly property var ic: ({
        apps: 0xF003B, terminal: 0xF018D, folder: 0xF024B, firefox: 0xF0239, spotify: 0xF04C7,
        code: 0xF0A1E, cog: 0xF0493, wifi: 0xF05A9, wifiOff: 0xF05AA, bluetooth: 0xF00AF,
        bluetoothOff: 0xF00B2, sun: 0xF05A8, headphones: 0xF02CB, play: 0xF040A, pause: 0xF03E4,
        next: 0xF04AD, prev: 0xF04AE, music: 0xF075A, lock: 0xF033E, logout: 0xF0343,
        restart: 0xF0709, power: 0xF0425, search: 0xF0349, volume: 0xF057E, monitor: 0xF0379,
        palette: 0xF03D8, image: 0xF02E9, steam: 0xF04D3, discord: 0xF066F
    })
    function icon(name) { return String.fromCodePoint(ic[name]) }
}
