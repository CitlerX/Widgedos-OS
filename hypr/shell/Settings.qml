import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Settings and power: opened by the gear in the dock
PanelWindow {
    id: win
    visible: ShellState.settingsOpen
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: Qt.rgba(0, 0, 0, 0.35)

    readonly property var items: [
        ["wifi", "Network", "nm-connection-editor"],
        ["bluetooth", "Bluetooth", "blueman-manager"],
        ["volume", "Sound", "pavucontrol"],
        ["monitor", "Displays", "nwg-displays"],
        ["palette", "Appearance", "nwg-look"],
        ["image", "Wallpaper", "@wallpaper"],
        ["steam", "Steam", "steam"],
        ["terminal", "Claude Code", "kitty sh -c 'claude || (echo; echo Claude Code is not installed; read)'"]
    ]
    readonly property var power: [
        ["lock", "Lock", "hyprlock"],
        ["logout", "Log out", "hyprctl dispatch 'hl.dsp.exit()'"],
        ["restart", "Restart", "systemctl reboot"],
        ["power", "Shut down", "systemctl poweroff"]
    ]

    MouseArea { anchors.fill: parent; onClicked: ShellState.settingsOpen = false }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 120 * win.s
        width: 560 * win.s; height: col.implicitHeight + 56 * win.s
        radius: 34 * win.s
        color: "transparent"
        GlassPanel { anchors.fill: parent; radius: parent.radius; bezel: 34 * win.s; fill: 0.42; tint: 0.04 }
        focus: true
        Keys.onEscapePressed: ShellState.settingsOpen = false
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            id: col
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 28 * win.s
            spacing: 18 * win.s
            Text { text: "Settings"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 26 * win.s; font.weight: Font.DemiBold }
            GridLayout {
                columns: 3; columnSpacing: 12 * win.s; rowSpacing: 12 * win.s
                Layout.fillWidth: true
                Repeater {
                    model: win.items
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; implicitHeight: 96 * win.s; radius: 22 * win.s
                        color: h.hovered ? Theme.cardHi : Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: Theme.line
                        Column {
                            anchors.centerIn: parent; spacing: 8 * win.s
                            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: modelData[0]; font.pixelSize: 30 * win.s }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * win.s }
                        }
                        HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: modelData[2] === "@wallpaper" ? ShellState.openWallpaper() : ShellState.run(modelData[2]) }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 12 * win.s
                Repeater {
                    model: win.power
                    RoundButton {
                        required property var modelData
                        s: win.s; icon: modelData[0]; Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true
                        onClicked: ShellState.run(modelData[2])
                    }
                }
            }
        }
    }
}
