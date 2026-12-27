pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi state for Controls and System Settings
Singleton {
    readonly property var devices: Networking.devices ? Networking.devices.values : []
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) || null
    readonly property var networks: wifi && wifi.networks ? wifi.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []
    readonly property var current: networks.find(n => n.connected) || null
    readonly property string label: wired ? "Ethernet" : current ? current.name : Networking.wifiEnabled ? "Not connected" : "Off"
    // menu bar: <-> on a cable (like macOS), signal bars on Wi-Fi, crossed out when not connected
    readonly property string barIcon: wired ? "ethernet" : current ? strengthIcon(current) : "wifiOff"
    function strengthIcon(n) { const v = n ? n.signalStrength : 0; return v > 0.75 ? "wifi4" : v > 0.5 ? "wifi3" : v > 0.25 ? "wifi2" : "wifi1" }
    function secured(n) { return n && n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe }
}
