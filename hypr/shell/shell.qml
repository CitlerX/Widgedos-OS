// Widgdows Shell: the Widgdows OS desktop on Hyprland (Quickshell)
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Component { Desktop {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { Dock {} }
    }
    Launcher {}
    Settings {}

    // qs -p /usr/share/widgdows/shell ipc call launcher toggle   (Hyprland binds the Super key to this)
    IpcHandler {
        target: "launcher"
        function toggle(): void { ShellState.toggleLauncher() }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { ShellState.toggleSettings() }
    }
}
