import QtQuick
import QtQuick.Layouts

// Processor and memory
Card {
    id: w
    property var item: ({})
    implicitWidth: 320 * s; implicitHeight: 170 * s
    hue: Theme.hue("system", 0.40); pad: 18
    RowLayout {
        anchors.fill: parent; spacing: 16 * w.s
        Repeater {
            model: [["chip", "CPU", Sys.cpu, "#64d2ff"], ["memory", "Memory", Sys.ram, "#bf5af2"]]
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true; spacing: 8 * w.s
                Ring {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 84 * w.s; implicitHeight: implicitWidth; thickness: 8 * w.s
                    value: modelData[2]; color: modelData[3]; label: Math.round(modelData[2] * 100) + "%"
                }
                Text { Layout.alignment: Qt.AlignHCenter; text: modelData[1]; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * w.s; font.weight: Font.Medium }
            }
        }
    }
}
