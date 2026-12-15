pragma Singleton
import QtQuick
import Quickshell

// Shared state between PulseBar, Pulse Island, Grove, Controls and System Settings
Singleton {
    id: st
    property bool groveOpen: false
    property bool controlsOpen: false
    property bool settingsOpen: false     // the System Settings window
    property bool storeOpen: false        // the Widgdows Store window
    property string settingsPane: "general"
    property bool islandOpen: false
    property bool boardOpen: false        // the Widgets panel (WidgetBoard.qml)
    property var appMenu: null    // the open right-click menu on an app (AppMenu.qml)
    property var bars: ({})       // screen name -> PulseBar (for where minimized windows go)
    function closeAll() { groveOpen = false; controlsOpen = false; islandOpen = false; boardOpen = false; appMenu = null }
    function toggleBoard() { const o = !boardOpen; closeAll(); boardOpen = o }
    // item: what was clicked (x, y: the pointer in it); scr: its screen; top: where its window starts on that screen
    function showAppMenu(entry, wins, item, x, y, scr, top) {
        if (!entry || !item) return;
        const p = item.mapToItem(null, x, y);
        appMenu = { entry: entry, wins: wins || [], screen: scr, x: p.x, y: p.y + (top || 0) };
    }
    function toggleGrove() { const o = !groveOpen; closeAll(); groveOpen = o }
    function toggleControls() { const o = !controlsOpen; closeAll(); controlsOpen = o }
    function openSettings(pane) { closeAll(); settingsPane = pane || settingsPane; settingsOpen = true; Hypr.bringBack("System Settings") }
    // GTK 4 apps follow color-scheme; GTK 3 apps (network editor, nwg-look, keyring prompt) need the dark theme itself
    function setDark(on) {
        Prefs.darkMode = on;
        Quickshell.execDetached(["sh", "-c", "gsettings set org.gnome.desktop.interface color-scheme " + (on ? "prefer-dark" : "default") +
            "; gsettings set org.gnome.desktop.interface gtk-theme " + (on ? "Adwaita-dark" : "Adwaita") +
            (Prefs.liquidGlass ? "; widgdows-glass on " + (on ? "dark" : "light") : "")]);   // the glass tint follows
    }
    function run(cmd) { closeAll(); Quickshell.execDetached(["sh", "-c", cmd]) }
    function launch(entry) { closeAll(); if (entry) entry.execute() }
}
