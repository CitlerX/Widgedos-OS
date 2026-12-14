pragma Singleton
import QtQuick
import Quickshell

// Shared state between the dock, the app launcher and the settings panel
Singleton {
    property bool launcherOpen: false
    property bool settingsOpen: false
    function toggleLauncher() { settingsOpen = false; launcherOpen = !launcherOpen }
    function toggleSettings() { launcherOpen = false; settingsOpen = !settingsOpen }
    function run(cmd) { launcherOpen = false; settingsOpen = false; Quickshell.execDetached(["sh", "-c", cmd]) }
}
