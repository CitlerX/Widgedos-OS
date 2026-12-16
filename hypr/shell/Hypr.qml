pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Window actions through Hyprland (Lua config: dispatchers are Lua calls)
Singleton {
    function sel(t) { const a = String(t.address || ""); return "address:" + (a.startsWith("0x") ? a : "0x" + a) }
    function q(s) { return JSON.stringify(s) }
    function run(lua) { Hyprland.dispatch(lua) }
    function focus(t) {
        if (isMinimized(t)) { restore(t); return }
        // hyprland.lua floats it over floating windows (fitted under the menu bar), focuses it and puts it on top
        Quickshell.execDetached(["hyprctl", "eval", `if widgdows_raise then widgdows_raise(${q(sel(t).slice(8))}) end`]);
    }
    // "minimize": the window flows into the PulseBar (MinimizeFx draws that) and waits in a hidden workspace,
    // where the PulseBar shows it as a thumbnail
    property var fx: ({})           // screen name -> MinimizeFx
    function fxFor(t) { const m = t && t.monitor ? t.monitor.name : ""; return fx[m] || null }
    function minimize(t) { if (!t) return; const f = fxFor(t); if (f && f.minimize(t)) return; hide(t) }
    function restore(t) { if (!t) return; const f = fxFor(t); if (f && f.restore(t)) return; show(t) }
    function hide(t) { run(`hl.dsp.window.move({ workspace = "special:minimized", window = ${q(sel(t))}, follow = false })`) }
    function show(t) {
        const ws = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
        run(`hl.dsp.window.move({ workspace = ${ws}, window = ${q(sel(t))} })`);
        run(`hl.dsp.focus({ window = ${q(sel(t))} })`);
    }
    // bring one of the shell's own windows (System Settings, the Store) back if it was minimized
    function bringBack(title) { const t = windows.find(w => w.title === title && appId(w) === "org.quickshell"); if (t) focus(t) }
    // after a full-screen panel (app switcher, Overview) has gone: while it closes, Hyprland gives the keyboard
    // back to the window under the pointer (follow_mouse), which won over the picked one
    property var pending: null
    Timer { id: soon; interval: 120; onTriggered: { Hypr.focus(Hypr.pending); Hypr.pending = null } }
    function focusSoon(t) { pending = t; soon.restart() }
    function close(t) { run(`hl.dsp.window.close({ window = ${q(sel(t))} })`) }
    function isMinimized(t) { return !!(t && t.workspace && String(t.workspace.name).indexOf("minimized") >= 0) }
    function appId(t) { const o = t ? t.lastIpcObject : null; return o && o["class"] ? String(o["class"]) : (t && t.wayland ? t.wayland.appId : "") }
    // no app id (an installer or splash window): no guess, or it showed as some random app such as Bluetooth Manager
    function entry(t) { const id = appId(t); return id ? DesktopEntries.heuristicLookup(id) : null }
    readonly property var windows: Hyprland.toplevels ? Hyprland.toplevels.values : []
    readonly property var minimized: windows.filter(t => isMinimized(t))
    Component.onCompleted: Hyprland.refreshToplevels()
    // keep window positions and classes fresh (used for the PulseBar and the minimize animation)
    Timer { id: later; interval: 120; onTriggered: Hyprland.refreshToplevels() }
    Timer { interval: 4000; running: true; repeat: true; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "activewindowv2", "fullscreen"].indexOf(e.name) >= 0) later.restart();
        }
    }
}
