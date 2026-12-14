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
    WallpaperPicker {}

    // qs -p /usr/share/widgdows/shell ipc call launcher toggle   (Hyprland binds the Super key to this)
    IpcHandler {
        target: "launcher"
        function toggle(): void { ShellState.toggleLauncher() }
    }
    IpcHandler {
        target: "wallpaper"
        function open(): void { ShellState.openWallpaper() }
        function set(id: string): void { Prefs.wallpaper = id }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { ShellState.toggleSettings() }
    }
}
