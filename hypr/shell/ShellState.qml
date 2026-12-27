pragma Singleton
import QtQuick
import Quickshell

// Shared state between PulseBar, Pulse Island, Grove, Controls and System Settings
Singleton {
    id: st
    property bool groveOpen: false
    property bool controlsOpen: false
    property bool notesOpen: false        // Notification Center (NotifCenter.qml)
    property bool settingsOpen: false     // the System Settings window
    property bool storeOpen: false        // the Widgdows Store window
    property string settingsPane: "general"
    property bool islandOpen: false
    property bool boardOpen: false        // the Widgets panel (WidgetBoard.qml)
    property bool overviewOpen: false     // all windows side by side, desktops on top (Overview.qml)
    property bool launchpadOpen: false    // the macOS layout's full-screen app pages (Launchpad.qml)
    property bool searchOpen: false       // the search bar in the middle of the screen (SearchBar.qml)
    property bool switcherOpen: false     // Super+Tab app switcher (Switcher.qml)
    property int switcherIdx: 0
    property double switchedAt: 0         // when the switcher last closed: the Super release that follows must not open Grove
    property var appMenu: null    // the open right-click menu on an app (AppMenu.qml)
    property var bars: ({})       // screen name -> PulseBar (for where minimized windows go)
    function closeAll() { launchpadOpen = false; overviewOpen = false; searchOpen = false; switcherOpen = false; groveOpen = false; controlsOpen = false; notesOpen = false; islandOpen = false; boardOpen = false; appMenu = null }
    function toggleBoard() { const o = !boardOpen; closeAll(); boardOpen = o }
    // item: what was clicked (x, y: the pointer in it); scr: its screen; top: where its window starts on that screen
    function showAppMenu(entry, wins, item, x, y, scr, top, left) {
        if (!entry || !item) return;
        const p = item.mapToItem(null, x, y);
        appMenu = { entry: entry, wins: wins || [], screen: scr, x: p.x + (left || 0), y: p.y + (top || 0) };
    }
    // the macOS layout opens the full-screen app pages instead of Grove
    function toggleGrove() {
        if (Prefs.mac) { if (!launchpadOpen && justClosed("launchpad")) return; const o = !launchpadOpen; closeAll(); launchpadOpen = o; return }
        const o = !groveOpen; closeAll(); groveOpen = o;
    }
    function toggleOverview() { const o = !overviewOpen; closeAll(); overviewOpen = o }
    function toggleSearch() { const o = !searchOpen; closeAll(); searchOpen = o }
    // a popover closed by a click outside it (its focus grab ended): when that click was on the popover's own
    // button, the button's toggle that follows must not open it again
    property var closedAt: ({})
    function closePopover(name) { closedAt[name] = Date.now(); st[name + "Open"] = false }
    function justClosed(name) { return Date.now() - (closedAt[name] || 0) < 300 }
    function toggleNotes() { if (!notesOpen && justClosed("notes")) return; const o = !notesOpen; closeAll(); notesOpen = o; if (o) Notifs.unread = 0 }
    function toggleControls() { if (!controlsOpen && justClosed("controls")) return; const o = !controlsOpen; closeAll(); controlsOpen = o }
    function openSettings(pane) { closeAll(); settingsPane = pane || settingsPane; settingsOpen = true; Hypr.bringBack("System Settings") }
    // GTK 4 apps follow color-scheme; GTK 3 apps (network editor, nwg-look, keyring prompt) need the dark theme itself
    function setDark(on) {
        Prefs.darkMode = on; Prefs.reloadHypr();   // window borders and title bars follow too
        Quickshell.execDetached(["sh", "-c", "gsettings set org.gnome.desktop.interface color-scheme " + (on ? "prefer-dark" : "default") +
            "; gsettings set org.gnome.desktop.interface gtk-theme " + (on ? "Adwaita-dark" : "Adwaita")]);
    }
    // restart and shut down ask first (they close every app); without a dialog program they just do it
    function power(what) {
        const off = what === "poweroff";
        run("zenity --question --no-markup --title='" + (off ? "Shut down" : "Restart") + "' --text='" + (off ? "Shut down" : "Restart") + " the computer now? Open apps are closed.' --ok-label='" + (off ? "Shut Down" : "Restart") + "' --cancel-label=Cancel; [ $? = 1 ] || systemctl " + what);
    }
    function run(cmd) { closeAll(); Quickshell.execDetached(["sh", "-c", cmd]) }
    function launch(entry) { closeAll(); if (entry) entry.execute() }
}
