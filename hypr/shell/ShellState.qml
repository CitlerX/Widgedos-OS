pragma Singleton
import QtQuick
import Quickshell

// Shared state between PulseBar, Pulse Island, Grove, Controls and System Settings
Singleton {
    id: st
    property bool groveOpen: false
    property bool controlsOpen: false
    property bool settingsOpen: false     // the System Settings window
    property string settingsPane: "general"
    property bool islandOpen: false
    property var bars: ({})       // screen name -> PulseBar (for where minimized windows go)
    function closeAll() { groveOpen = false; controlsOpen = false; islandOpen = false }
    function toggleGrove() { const o = !groveOpen; closeAll(); groveOpen = o }
    function toggleControls() { const o = !controlsOpen; closeAll(); controlsOpen = o }
    function openSettings(pane) { closeAll(); settingsPane = pane || settingsPane; settingsOpen = true }
    function run(cmd) { closeAll(); Quickshell.execDetached(["sh", "-c", cmd]) }
    function launch(entry) { closeAll(); if (entry) entry.execute() }
}
