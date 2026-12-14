import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth

// Quick toggles: Wi-Fi, Bluetooth, brightness
Card {
    id: card
    implicitHeight: 112 * s
    property int bright: -1
    Process {
        id: readBright
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector { onStreamFinished: card.bright = parseInt(text) || -1 }
    }
    Component.onCompleted: readBright.running = true
    RowLayout {
        anchors.fill: parent
        RoundButton {
            s: card.s; Layout.alignment: Qt.AlignVCenter
            icon: Networking.wifiEnabled ? "wifi" : "wifiOff"; active: Networking.wifiEnabled
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }
        Item { Layout.fillWidth: true }
        RoundButton {
            s: card.s; Layout.alignment: Qt.AlignVCenter
            readonly property var ad: Bluetooth.defaultAdapter
            icon: ad && ad.enabled ? "bluetooth" : "bluetoothOff"; active: !!(ad && ad.enabled)
            onClicked: if (ad) ad.enabled = !ad.enabled
        }
        Item { Layout.fillWidth: true }
        RoundButton {
            s: card.s; Layout.alignment: Qt.AlignVCenter
            icon: "sun"; active: card.bright >= 70
            onClicked: {   // 30 -> 70 -> 100 -> 30
                const next = card.bright < 50 ? 70 : card.bright < 90 ? 100 : 30;
                Quickshell.execDetached(["brightnessctl", "set", next + "%"]); card.bright = next;
            }
        }
    }
}
