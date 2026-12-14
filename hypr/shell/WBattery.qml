import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

// Batteries: this computer and connected Bluetooth devices (headphones, mouse, controller)
Card {
    id: w
    property var item: ({})
    implicitWidth: 320 * s; implicitHeight: 150 * s
    hue: Theme.hue("battery", 0.36); pad: 18
    readonly property var rows: {
        const r = [];
        if (Sys.hasBattery) r.push({ icon: Sys.charging ? "charging" : "battery", value: Sys.battery, name: "This computer" });
        for (const d of (Bluetooth.devices ? Bluetooth.devices.values : []))
            if (d.connected) r.push({ icon: String(d.icon).indexOf("audio") >= 0 ? "headphones" : "bluetooth", value: d.batteryAvailable ? d.battery : -1, name: d.name || d.deviceName });
        if (!r.length) r.push({ icon: "power", value: 1, name: "Plugged in" });
        return r.slice(0, 4);
    }
    RowLayout {
        anchors.fill: parent; spacing: 12 * w.s
        Repeater {
            model: w.rows
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true; spacing: 6 * w.s
                Ring {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 66 * w.s; implicitHeight: implicitWidth; thickness: 6 * w.s
                    value: modelData.value < 0 ? 0 : modelData.value; icon: modelData.icon
                    color: modelData.value >= 0 && modelData.value < 0.2 ? "#ff453a" : "#30d158"
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.value < 0 ? "On" : Math.round(modelData.value * 100) + "%"
                    color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * w.s; font.weight: Font.DemiBold
                }
            }
        }
    }
}
