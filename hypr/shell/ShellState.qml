pragma Singleton
import QtQuick
import Quickshell

// Shared state between the dock, the app launcher and the settings panel
Singleton {
    property bool launcherOpen: false
    property bool settingsOpen: false
    property bool wallpaperOpen: false
    function toggleLauncher() { settingsOpen = false; launcherOpen = !launcherOpen }
    function toggleSettings() { launcherOpen = false; wallpaperOpen = false; settingsOpen = !settingsOpen }
    function openWallpaper() { settingsOpen = false; launcherOpen = false; wallpaperOpen = true }
    function run(cmd) { launcherOpen = false; settingsOpen = false; wallpaperOpen = false; Quickshell.execDetached(["sh", "-c", cmd]) }
}
