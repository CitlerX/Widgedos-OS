import QtQuick
import QtQuick.Layouts
import Quickshell

// How far through the day, the week, the month and the year we are
Card {
    id: w
    implicitWidth: 300 * s; implicitHeight: 170 * s
    hue: Theme.hue("timer", 0.32); pad: 18
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var rows: {
        const d = clk.date, y = d.getFullYear(), m = d.getMonth();
        const day = (d.getHours() * 60 + d.getMinutes()) / 1440;
        const week = (((d.getDay() + 6) % 7) + day) / 7;
        const month = (d.getDate() - 1 + day) / new Date(y, m + 1, 0).getDate();
        const year = (d - new Date(y, 0, 1)) / (new Date(y + 1, 0, 1) - new Date(y, 0, 1));
        return [["Day", day], ["Week", week], ["Month", month], [String(y), year]];
    }
    ColumnLayout {
        anchors.fill: parent; spacing: 6 * w.s
        Repeater {
            model: w.rows
            RowLayout {
                required property var modelData
                Layout.fillWidth: true; spacing: 10 * w.s
                Text { Layout.preferredWidth: 54 * w.s; text: modelData[0]; color: Theme.text; font.family: w.ui; font.pixelSize: 13 * w.s; font.weight: Font.DemiBold }
                Rectangle {
                    Layout.fillWidth: true; height: 7 * w.s; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.18)
                    Rectangle { width: parent.width * modelData[1]; height: parent.height; radius: parent.radius; color: "#ff9f0a" }
                }
                Text { Layout.preferredWidth: 38 * w.s; horizontalAlignment: Text.AlignRight; text: Math.floor(modelData[1] * 100) + "%"; color: Theme.dim; font.family: w.ui; font.pixelSize: 12 * w.s }
            }
        }
    }
}
