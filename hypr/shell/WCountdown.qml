import QtQuick
import QtQuick.Layouts
import Quickshell

// Days until something (holidays, a birthday, the exam)
Card {
    id: w
    implicitWidth: 220 * s; implicitHeight: 170 * s
    hue: Theme.hue("calendar", 0.38); pad: 18
    SystemClock { id: clk; precision: SystemClock.Hours }
    readonly property date target: item.date ? new Date(item.date + "T00:00:00") : new Date(clk.date.getFullYear(), 11, 24)
    readonly property int days: Math.max(0, Math.ceil((target - clk.date) / 864e5))
    ColumnLayout {
        anchors.fill: parent; spacing: 0
        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: item.label || "Christmas Eve"; color: Theme.text; font.family: w.ui; font.pixelSize: 15 * w.s; font.weight: Font.DemiBold }
        Item { Layout.fillHeight: true }
        Text { text: w.days; color: Theme.text; font.family: w.ui; font.pixelSize: 58 * w.s; font.weight: Font.Bold }
        Text { text: w.days === 1 ? "day to go" : "days to go"; color: Theme.dim; font.family: w.ui; font.pixelSize: 13 * w.s }
    }
}
