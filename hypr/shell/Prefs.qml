pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Saved Widgdows settings: ~/.config/widgdows/settings.json
Singleton {
    property alias wallpaper: data.wallpaper        // "widgdows" or "we:<workshop id>"
    property alias weFps: data.weFps
    property alias weMuted: data.weMuted
    property alias accent: data.accent
    property alias theme: data.theme                  // no longer used: the old colour themes are accent colours now
    property alias dockScale: data.dockScale
    property alias dockMagnify: data.dockMagnify
    property alias showWidgets: data.showWidgets
    property alias clock24: data.clock24
    property alias nightShift: data.nightShift
    property alias reduceTransparency: data.reduceTransparency
    property alias reduceMotion: data.reduceMotion
    property alias liquidGlass: data.liquidGlass      // see-through, blurred app windows too (hyprland.lua reads it)
    property alias pinned: data.pinned                // taskbar (PulseBar)
    property alias startPinned: data.startPinned      // Start (Grove's "Pinned")
    property alias boardWidgets: data.boardWidgets    // the Widgets panel (widget types, see Widgets.boardAdd)
    property alias islandReserve: data.islandReserve
    property alias dnd: data.dnd
    property alias darkMode: data.darkMode
    property alias barAutoHide: data.barAutoHide
    property alias layout: data.layout                // "orchard" or "mac" (menu bar, notch, classic dock)
    property alias weatherCity: data.weatherCity      // empty: find the city from the internet connection
    readonly property bool mac: true                  // one macOS-like design; the Orchard layout is gone (redesign)
    property alias menuBar: data.menuBar              // the menu bar at the top (always on in the macOS layout)
    readonly property bool showMenuBar: true
    property alias notch: data.notch
    property alias hotCorner: data.hotCorner          // the top-left corner opens Overview                  // the island becomes a notch when the pointer reaches the top

    // hyprland.lua reads the layout (floating windows in the macOS layout): load it again once the file is saved
    function reloadHypr() { Quickshell.execDetached(["sh", "-c", "sleep 1; hyprctl reload"]) }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/widgdows/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) { data.macVersion = 1; writeAdapter() } }
        // Widgdows looks like macOS by default now: older settings move to the macOS layout once (Settings > Desktop can go back)
        onLoaded: if (data.macVersion < 1) { data.macVersion = 1; if (data.layout !== "mac") { data.layout = "mac"; Widgets.usePreset("mac"); reloadHypr() } }
        JsonAdapter {
            id: data
            property string wallpaper: "photo:lake-sherburne"
            property int weFps: 30
            property bool weMuted: true
            property string accent: "#0a84ff"
            property string theme: "grey"
            property real dockScale: 1.0
            property bool dockMagnify: true
            property bool showWidgets: true
            property bool clock24: true
            property bool nightShift: false
            property bool reduceTransparency: false
            property bool reduceMotion: false
            property bool liquidGlass: false
            // PulseBar apps (desktop file ids)
            property var pinned: ["org.gnome.Nautilus", "firefox", "kitty", "discord", "steam", "spotify-launcher"]
            property var boardWidgets: ["weather", "calendar", "vinyl", "system", "timer", "notes"]
            property var startPinned: ["firefox", "org.gnome.Nautilus", "claude-desktop", "discord", "widgdows-store", "kitty", "spotify-launcher", "steam"]
            property bool islandReserve: true
            property bool dnd: false
            property bool darkMode: true
            property bool barAutoHide: false
            property string layout: "mac"
            property int macVersion: 0          // 1 once the move to the macOS layout is done (onLoaded)
            property string weatherCity: ""
            property bool notch: false          // off: the island just grows when you point at it
            property bool menuBar: true
            property bool hotCorner: true
        }
    }
}
