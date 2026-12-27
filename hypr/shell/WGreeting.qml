import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// "Good evening, Name" with the date
Item {
    id: w
    property real s: 1
    property Item glass: null
    property var item: ({})
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    implicitWidth: 520 * s; implicitHeight: col.implicitHeight
    SystemClock { id: clk; precision: SystemClock.Minutes }
    property string who: ""
    Process { running: true; command: ["sh", "-c", "getent passwd \"$(id -un)\" | cut -d: -f5 | cut -d, -f1 | cut -d' ' -f1"]; stdout: StdioCollector { onStreamFinished: w.who = text.trim() } }
    readonly property int h: clk.date.getHours()
    readonly property string hello: h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
    Column {
        id: col
        Text { text: w.hello + ((w.item.label || w.who) ? "," : ""); color: Theme.text; font.family: w.ui; font.pixelSize: 44 * w.s; font.weight: Font.Bold; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.25) }
        Text { visible: !!(w.item.label || w.who); text: w.item.label || w.who; color: Theme.text; font.family: w.ui; font.pixelSize: 44 * w.s; font.weight: Font.Light; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.25) }
        Text { topPadding: 6 * w.s; text: Qt.formatDate(clk.date, "dddd d MMMM"); color: Qt.rgba(1, 1, 1, 0.8); font.family: w.ui; font.pixelSize: 18 * w.s }
    }
}
