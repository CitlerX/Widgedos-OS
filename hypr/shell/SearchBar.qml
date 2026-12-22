import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Search (Super+Space): one 640 wide field a quarter down the screen; results grow under it. Apps, actions
// ("dark mode", "lock"), files in your home folder, sums ("12*4" copies 48), timers ("timer 5") and the web,
// best match first and selected; Enter opens it. Only the field is a window: a click anywhere else closes it.
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.searchOpen
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    readonly property real pad: 36 * s           // room for the shadow
    anchors { top: true }
    margins.top: (screen ? screen.height : 1080) * 0.25 - pad
    implicitWidth: panel.width + 2 * pad; implicitHeight: panel.height + 2 * pad
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-search"
    WlrLayershell.keyboardFocus: ShellState.searchOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    readonly property var apps: (DesktopEntries.applications ? DesktopEntries.applications.values : []).filter(e => !e.noDisplay)
    readonly property string q: field.text
    property var files: []
    property int sel: 0
    readonly property var rows: {
        if (!q.trim()) return [];
        const r = [], calc = Find.calc(q), timer = Find.timer(q);
        if (calc !== null) r.push({ kind: "calc", title: String(calc), sub: q + " =  (Enter copies it)" });
        const ql = q.trim().toLowerCase();
        for (const a of win.actions) if (a[0].some(k => k.startsWith(ql) || (ql.length >= 3 && k.indexOf(ql) >= 0))) r.push({ kind: "action", title: a[1], sub: "Action", run: a[2] });
        if (timer !== null) r.push({ kind: "timer", title: "Start a " + Timers.fmt(Math.round(timer * 60)) + " timer", sub: "Shows in the menu bar" });
        for (const e of Find.search(q, apps).slice(0, 6)) r.push({ kind: "app", e: e, title: e.name, sub: e.genericName || e.comment || "Application" });
        for (const f of files) r.push({ kind: "file", path: f, title: f.split("/").pop(), sub: f.replace(Quickshell.env("HOME"), "~") });
        r.push({ kind: "web", title: "Search the web for “" + q + "”", sub: "Firefox" });
        return r;
    }
    // [words it answers to, title, what it does]
    readonly property var actions: [
        [["dark mode", "dark"], "Turn Dark Mode " + (Prefs.darkMode ? "off" : "on"), () => { ShellState.closeAll(); ShellState.setDark(!Prefs.darkMode) }],
        [["light mode", "light"], "Turn Dark Mode " + (Prefs.darkMode ? "off" : "on"), () => { ShellState.closeAll(); ShellState.setDark(!Prefs.darkMode) }],
        [["do not disturb", "focus"], (Prefs.dnd ? "Turn off" : "Turn on") + " Do Not Disturb", () => { ShellState.closeAll(); Prefs.dnd = !Prefs.dnd }],
        [["lock", "lock screen"], "Lock Screen", () => ShellState.run("widgdows-lock")],
        [["sleep"], "Sleep", () => ShellState.run("systemctl suspend")],
        [["restart", "reboot"], "Restart…", () => { ShellState.closeAll(); ShellState.power("reboot") }],
        [["shut down", "power off"], "Shut Down…", () => { ShellState.closeAll(); ShellState.power("poweroff") }],
        [["settings", "system settings", "preferences"], "System Settings", () => ShellState.openSettings("general")],
        [["overview", "mission"], "Overview", () => ShellState.toggleOverview()]]
    function act(row) {
        if (!row) return;
        if (row.kind === "action") { row.run(); return }
        if (row.kind === "app") ShellState.launch(row.e);
        else if (row.kind === "file") { ShellState.closeAll(); Quickshell.execDetached(["xdg-open", row.path]) }
        else if (row.kind === "calc") { ShellState.closeAll(); Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy", "sh", row.title]) }
        else if (row.kind === "timer") { ShellState.closeAll(); Timers.start(Find.timer(q)) }
        else if (row.kind === "web") { ShellState.closeAll(); Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]) }
    }
    Connections {
        target: ShellState
        function onSearchOpenChanged() { if (ShellState.searchOpen) { field.text = ""; win.files = []; win.sel = 0; field.forceActiveFocus() } }
    }

    // files: names under the home folder (hidden folders skipped), a moment after you stop typing
    Timer { id: fileLater; interval: 220; onTriggered: { finder.running = false; if (win.q.trim().length >= 2) finder.running = true } }
    Process {
        id: finder
        command: ["sh", "-c", "find \"$HOME\" -maxdepth 5 -name '.*' -prune -o -iname \"*$1*\" -print 2>/dev/null | head -n 5", "sh", win.q.trim().replace(/[\[\]*?\\]/g, "")]
        stdout: StdioCollector { onStreamFinished: win.files = text.split("\n").filter(x => x !== "") }
    }

    HyprlandFocusGrab { active: ShellState.searchOpen; windows: [win]; onCleared: ShellState.closePopover("search") }

    Item {
        id: panel
        x: win.pad; y: win.pad
        width: 640 * win.s
        height: 52 * win.s + (list.count ? Math.min(list.contentHeight, 440 * win.s) + 14 * win.s : 0)
        GlassPanel { anchors.fill: parent; radius: Theme.r.popover * win.s; shadow: true }
        MouseArea { anchors.fill: parent }

        Glyph { x: 18 * win.s; y: 26 * win.s - height / 2; name: "search"; font.pixelSize: 22 * win.s; color: Theme.dim }
        TextInput {
            id: field
            x: 52 * win.s; width: parent.width - 70 * win.s; height: 52 * win.s
            verticalAlignment: TextInput.AlignVCenter; clip: true
            color: Theme.text; font.family: Theme.ui; font.pixelSize: 22 * win.s; selectionColor: Theme.accent
            onTextChanged: { win.sel = 0; win.files = []; fileLater.restart() }
            Keys.onEscapePressed: { if (text) text = ""; else ShellState.searchOpen = false }
            Keys.onDownPressed: win.sel = Math.min(win.sel + 1, Math.max(0, win.rows.length - 1))
            Keys.onUpPressed: win.sel = Math.max(0, win.sel - 1)
            Keys.onReturnPressed: win.act(win.rows[win.sel])
            Keys.onEnterPressed: win.act(win.rows[win.sel])
            Text { visible: !field.text; anchors.verticalCenter: parent.verticalCenter; text: "Search"; color: Theme.faint; font: field.font }
        }
        Rectangle { visible: list.count > 0; x: 0; y: 52 * win.s; width: parent.width; height: 1; color: Theme.line }

        ListView {
            id: list
            x: 8 * win.s; y: 60 * win.s; width: parent.width - 16 * win.s; height: parent.height - y - 6 * win.s
            clip: true; model: win.rows; currentIndex: win.sel; boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width; height: 40 * win.s; radius: 12 * win.s
                color: index === win.sel ? Theme.accent : (rh.hovered ? Theme.hover : "transparent")
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 10 * win.s; anchors.rightMargin: 12 * win.s; spacing: 12 * win.s
                    Item {
                        Layout.preferredWidth: 28 * win.s; Layout.preferredHeight: 28 * win.s
                        IconImage {
                            anchors.fill: parent; visible: modelData.kind === "app"
                            source: modelData.kind === "app" ? Quickshell.iconPath(modelData.e.icon, "application-x-executable") : ""
                        }
                        Glyph {
                            anchors.centerIn: parent; visible: modelData.kind !== "app"; font.pixelSize: 22 * win.s
                            name: ({ calc: "calc", timer: "timer", web: "web", file: "folderO", action: "cog" })[modelData.kind] || "apps"; color: index === win.sel ? "white" : Theme.text
                        }
                    }
                    Text { text: modelData.title; color: index === win.sel ? "white" : Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s; elide: Text.ElideRight; Layout.maximumWidth: list.width * 0.5 }
                    Text { Layout.fillWidth: true; text: modelData.sub; elide: Text.ElideMiddle; color: index === win.sel ? Qt.rgba(1, 1, 1, 0.8) : Theme.dim; font.family: Theme.ui; font.pixelSize: 12.5 * win.s }
                }
                HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: win.act(modelData) }
            }
        }
    }
}
