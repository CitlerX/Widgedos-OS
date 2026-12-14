import QtQuick
import QtQuick.Layouts
import Quickshell

// This month, today circled
Card {
    id: w
    property var item: ({})
    readonly property bool small: !!item.small
    readonly property real k: small ? 0.66 : 1        // the small one (macOS-style) has smaller type
    implicitWidth: (small ? 170 : 320) * s; implicitHeight: (small ? 170 : 300) * s
    hue: Theme.hue("calendar", 0.40); pad: small ? 12 : 20
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date d: clock.date
    readonly property int first: (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7   // weeks start on Monday
    readonly property int days: new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
    ColumnLayout {
        anchors.fill: parent; spacing: 6 * w.k * w.s
        RowLayout {
            Text { text: w.small ? Qt.formatDate(w.d, "MMMM").toUpperCase() : Qt.formatDate(w.d, "MMMM"); color: "#ff6482"; font.family: Theme.ui; font.pixelSize: 20 * w.k * w.s; font.weight: Font.Bold }
            Item { Layout.fillWidth: true }
            Text { visible: !w.small; text: Qt.formatDate(w.d, "yyyy"); color: Theme.dim; font.family: Theme.ui; font.pixelSize: 16 * w.s }
        }
        GridLayout {
            columns: 7; rowSpacing: 2 * w.s; columnSpacing: 0
            Layout.fillWidth: true; Layout.fillHeight: true
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Text { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * w.k * w.s; font.weight: Font.DemiBold }
            }
            Repeater {
                model: w.first + w.days
                Item {
                    required property int index
                    readonly property int day: index - w.first + 1
                    readonly property bool today: day === w.d.getDate()
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.92; height: width; radius: width / 2; color: "#ff375f"; visible: parent.today }
                    Text {
                        anchors.centerIn: parent; visible: parent.day > 0; text: parent.day
                        color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * w.k * w.s; font.weight: parent.today ? Font.Bold : Font.Normal
                        opacity: (index % 7) > 4 && !parent.today ? 0.6 : 1
                    }
                }
            }
        }
    }
}
