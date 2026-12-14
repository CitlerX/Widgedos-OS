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
        ["spotify", "spotify-launcher || spotify"],
        ["code", "code"]
    ]

    Rectangle {
        id: bar
        width: row.width + 28 * win.s
        height: 78 * win.s
        radius: height / 2
        color: Theme.card
        border.width: 1; border.color: Theme.line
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
