import QtQuick
import Quickshell

// The big dot-matrix clock: hours over minutes, date below
Column {
    property real s: 1
    spacing: -40 * s
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Text {
        text: Qt.formatDateTime(clock.date, "hh")
        font.family: Theme.dots; font.pixelSize: 250 * parent.s; font.weight: 800; font.variableAxes: ({ "ROND": 100 })
        color: Theme.text
    }
    Text {
        text: Qt.formatDateTime(clock.date, "mm")
        font.family: Theme.dots; font.pixelSize: 250 * parent.s; font.weight: 800; font.variableAxes: ({ "ROND": 100 })
        color: Theme.text
    }
    Text {
        topPadding: 52 * parent.s
        text: Qt.formatDateTime(clock.date, "ddd, MMM d")
        font.family: Theme.ui; font.pixelSize: 24 * parent.s; font.weight: Font.Medium
        color: Theme.dim
    }
}
