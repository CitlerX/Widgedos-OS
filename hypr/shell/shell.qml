// Widgdows Shell: the Orchard desktop for Widgdows OS on Hyprland (Quickshell).
// PulseBar, Pulse Island, Grove, Controls, desktop widgets and window animations.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    // no live reload: an update replacing these files mid-way reloaded the shell half-updated and killed
    // the Software Update window; Software Update restarts the shell itself when it is done
    settings.watchFiles: false
    Variants { model: Quickshell.screens; delegate: Component { Desktop {} } }
    Variants { model: Quickshell.screens; delegate: Component { PulseBar {} } }
    Variants { model: Quickshell.screens; delegate: Component { MenuBar {} } }
    Variants { model: Quickshell.screens; delegate: Component { PulseIsland {} } }
    Variants { model: Quickshell.screens; delegate: Component { MinimizeFx {} } }
    Variants { model: Quickshell.screens; delegate: Component { HotCorner {} } }
    Grove {}
    Controls {}
    NotifCenter {}
    WidgetBoard {}
    SystemSettings {}
    Store {}
    Launchpad {}
    AppMenu {}          // after Grove and Launchpad: opens on top of them
    Overview {}
    Banners {}
    SearchBar {}
    Switcher { id: switcher }

    // bring back Night Shift and the app colour scheme after logging in
    Timer {
        interval: 1500; running: true
        onTriggered: {
            if (Prefs.nightShift) Quickshell.execDetached(["sh", "-c", "pkill hyprsunset; hyprsunset -t 4200 >/dev/null 2>&1 &"]);
            Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", Prefs.darkMode ? "prefer-dark" : "default"]);
            // the macOS-style icons and pointer for apps, unless you picked others yourself (nwg-look)
            Quickshell.execDetached(["sh", "-c", "k=org.gnome.desktop.interface; [ -d /usr/share/icons/WhiteSur-dark ] || exit 0; " +
                "case \"$(gsettings get $k icon-theme)\" in \"'Adwaita'\"|\"'WhiteSur'\"|\"'WhiteSur-dark'\") gsettings set $k icon-theme " + (Prefs.darkMode ? "WhiteSur-dark" : "WhiteSur") + ";; esac; " +
                "[ \"$(gsettings get $k cursor-theme)\" = \"'Adwaita'\" ] && gsettings set $k cursor-theme WhiteSur-cursors; exit 0"]);
        }
    }

    // qs -p /usr/share/widgdows/shell ipc call <target> <function>   (Hyprland's key bindings use these)
    IpcHandler {
        target: "launcher"
        function toggle(): void { ShellState.toggleGrove() }
        // tap Super: Grove, but not the release that ends Super+Tab
        function superUp(): void { if (ShellState.switcherOpen) switcher.commit(); else if (Date.now() - ShellState.switchedAt > 700) ShellState.toggleGrove() }
    }
    IpcHandler {
        target: "overview"
        function toggle(): void { ShellState.toggleOverview() }
    }
    IpcHandler {
        target: "search"
        function toggle(): void { ShellState.toggleSearch() }
    }
    IpcHandler {
        target: "switcher"
        function next(): void { switcher.step(1) }
        function prev(): void { switcher.step(-1) }
        function commit(): void { switcher.commit() }
    }
    IpcHandler {
        target: "store"
        function open(): void { ShellState.closeAll(); ShellState.storeOpen = true; Hypr.bringBack("Widgdows Store") }
    }
    IpcHandler {
        target: "controls"
        function toggle(): void { ShellState.toggleControls() }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { if (ShellState.settingsOpen && !Hypr.isMinimized(Hypr.windows.find(w => w.title === "System Settings"))) ShellState.settingsOpen = false; else ShellState.openSettings("") }
        function open(pane: string): void { ShellState.openSettings(pane) }
    }
    IpcHandler {
        target: "widgets"
        function edit(): void { ShellState.closeAll(); Widgets.editing = !Widgets.editing }
        function board(): void { ShellState.toggleBoard() }
        function add(type: string): void { Widgets.add(type) }
    }
    IpcHandler {
        target: "windows"
        function minimize(): void { Hypr.minimize(Hyprland.activeToplevel) }
        function restoreLast(): void { const m = Hypr.minimized; if (m.length) Hypr.restore(m[m.length - 1]) }
    }
    IpcHandler {
        target: "wallpaper"
        function set(id: string): void { Prefs.wallpaper = id }
        function open(): void { ShellState.openSettings("wallpaper") }
    }
    IpcHandler {
        target: "layout"
        function set(name: string): void { if (name === "mac" || name === "orchard") { Prefs.layout = name; Widgets.usePreset(name); Prefs.reloadHypr() } }
    }
    IpcHandler {
        target: "timer"
        function start(minutes: real): void { Timers.start(minutes) }
    }
}
