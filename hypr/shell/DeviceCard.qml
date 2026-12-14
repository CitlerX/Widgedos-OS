import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

// The connected Bluetooth device (headphones) with its battery
Card {
    id: card
    implicitHeight: 150 * s
    readonly property var dev: {
        const ds = Bluetooth.devices ? Bluetooth.devices.values : [];
        for (const d of ds) if (d.connected) return d;
        return null;
    }
    RowLayout {
        anchors.fill: parent
        spacing: 20 * card.s
        Glyph { name: "headphones"; font.pixelSize: 76 * card.s; Layout.preferredWidth: 90 * card.s }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4 * card.s
            Text {
                text: card.dev ? (card.dev.name || card.dev.deviceName) : "No device"
                color: Theme.text; font.family: Theme.ui; font.pixelSize: 22 * card.s; font.weight: Font.DemiBold
                elide: Text.ElideRight; Layout.fillWidth: true
            }
            Text {
                text: card.dev && card.dev.batteryAvailable ? Math.round(card.dev.battery * 100) + "%" : (card.dev ? "Connected" : "Bluetooth")
                color: Theme.dim; font.family: Theme.ui; font.pixelSize: 17 * card.s
            }
        }
    }
}
