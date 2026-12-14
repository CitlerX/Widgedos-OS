import QtQuick
import Quickshell
import Quickshell.Wayland

// The dock at the bottom of each screen
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    anchors.bottom: true
    margins.bottom: 16 * s
    implicitWidth: bar.width
    implicitHeight: bar.height
    exclusiveZone: implicitHeight + 16 * s
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "widgdows-dock"
    color: "transparent"

    // the apps in the dock: icon, command
    readonly property var apps: [
        ["terminal", "kitty"],
        ["folder", "nautilus"],
        ["firefox", "firefox"],
        ["discord", "discord"],
        ["steam", "steam"],
        ["spotify", "spotify-launcher || spotify"],
        ["code", "code"]
    ]

    Item {
        id: bar
        width: row.width + 28 * win.s
        height: 78 * win.s
        GlassPanel { anchors.fill: parent; radius: height / 2; bezel: 30 * win.s; fill: 0.22; tint: 0.05 }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 14 * win.s
            DockButton { s: win.s; icon: "apps"; onClicked: ShellState.toggleLauncher() }
            Rectangle { width: 1; height: 34 * win.s; anchors.verticalCenter: parent.verticalCenter; color: Theme.line }
            Repeater {
                model: win.apps
                DockButton { required property var modelData; s: win.s; icon: modelData[0]; onClicked: ShellState.run(modelData[1]) }
            }
            Rectangle { width: 1; height: 34 * win.s; anchors.verticalCenter: parent.verticalCenter; color: Theme.line }
            DockButton { s: win.s; icon: "cog"; onClicked: ShellState.toggleSettings() }
        }
    }
}
