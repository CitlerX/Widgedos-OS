import QtQuick
import QtQuick.Effects
import Quickshell

// The big dot-matrix clock: hours over minutes, date below (no card, a soft shadow on the photo)
Item {
    id: w
    property real s: 1
    property Item glass: null
    property var item: ({})
    readonly property color fg: Theme.inkOf(item, Theme.text)
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    implicitWidth: 520 * s; implicitHeight: col.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Column {
        id: col
        spacing: -40 * w.s
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.8; shadowOpacity: 0.45; shadowVerticalOffset: 4 }
        Text {
            text: Qt.formatDateTime(clock.date, Prefs.clock24 ? "HH" : "hh")
            font.family: w.item && w.item.font ? w.ui : Theme.dots; font.pixelSize: 250 * w.s; font.weight: 800; font.variableAxes: ({ "ROND": 100 })
            color: w.fg
        }
        Text {
            text: Qt.formatDateTime(clock.date, "mm")
            font.family: w.item && w.item.font ? w.ui : Theme.dots; font.pixelSize: 250 * w.s; font.weight: 800; font.variableAxes: ({ "ROND": 100 })
            color: w.fg
        }
        Text {
            topPadding: 52 * w.s
            text: Qt.formatDateTime(clock.date, "dddd d MMMM")
            font.family: w.ui; font.pixelSize: 26 * w.s; font.weight: Font.Medium
            color: w.fg
        }
    }
}
