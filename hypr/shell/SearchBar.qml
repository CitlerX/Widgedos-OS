import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Search (Super+Space): one search field in the middle of the screen. Apps, files in your home folder,
// sums ("12*4" copies 48), timers ("timer 5") and the web, best match first; Enter opens it.
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.searchOpen
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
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
        if (timer !== null) r.push({ kind: "timer", title: "Start a " + Timers.fmt(Math.round(timer * 60)) + " timer", sub: "Shows in the Pulse Island" });
        for (const e of Find.search(q, apps).slice(0, 6)) r.push({ kind: "app", e: e, title: e.name, sub: e.genericName || e.comment || "Application" });
        for (const f of files) r.push({ kind: "file", path: f, title: f.split("/").pop(), sub: f.replace(Quickshell.env("HOME"), "~") });
        r.push({ kind: "web", title: "Search the web for “" + q + "”", sub: "Firefox" });
        return r;
    }
    function act(row) {
        if (!row) return;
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

    MouseArea { anchors.fill: parent; onClicked: ShellState.searchOpen = false }

    Item {
        id: panel
        width: Math.min(700 * win.s, win.width - 60 * win.s)
        height: 64 * win.s + (list.count ? Math.min(list.contentHeight, 440 * win.s) + 14 * win.s : 0)
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height * 0.22
        GlassPanel { anchors.fill: parent; radius: 22 * win.s; bezel: 20 * win.s; fill: 0.74; tint: 0.05 }
        MouseArea { anchors.fill: parent }

        Glyph { x: 20 * win.s; y: 32 * win.s - height / 2; name: "search"; font.pixelSize: 26 * win.s; color: Theme.dim }
        TextInput {
            id: field
            x: 60 * win.s; width: parent.width - 80 * win.s; height: 64 * win.s
            verticalAlignment: TextInput.AlignVCenter; clip: true
            color: Theme.text; font.family: Theme.ui; font.pixelSize: 24 * win.s; selectionColor: Theme.accent
            onTextChanged: { win.sel = 0; win.files = []; fileLater.restart() }
            Keys.onEscapePressed: { if (text) text = ""; else ShellState.searchOpen = false }
            Keys.onDownPressed: win.sel = Math.min(win.sel + 1, Math.max(0, win.rows.length - 1))
            Keys.onUpPressed: win.sel = Math.max(0, win.sel - 1)
            Keys.onReturnPressed: win.act(win.rows[win.sel])
            Keys.onEnterPressed: win.act(win.rows[win.sel])
            Text { visible: !field.text; anchors.verticalCenter: parent.verticalCenter; text: "Search"; color: Theme.dim; font: field.font }
        }
        Rectangle { visible: list.count > 0; x: 0; y: 64 * win.s; width: parent.width; height: 1; color: Theme.line }

        ListView {
            id: list
            x: 8 * win.s; y: 72 * win.s; width: parent.width - 16 * win.s; height: parent.height - y - 6 * win.s
            clip: true; model: win.rows; currentIndex: win.sel; boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width; height: 44 * win.s; radius: 10 * win.s
                color: index === win.sel ? Theme.accent : (rh.hovered ? Qt.rgba(1, 1, 1, 0.07) : "transparent")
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
                            name: ({ calc: "calc", timer: "timer", web: "web", file: "folderO" })[modelData.kind] || "apps"
                        }
                    }
                    Text { text: modelData.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * win.s; elide: Text.ElideRight; Layout.maximumWidth: list.width * 0.5 }
                    Text { Layout.fillWidth: true; text: modelData.sub; elide: Text.ElideMiddle; color: index === win.sel ? Qt.rgba(1, 1, 1, 0.8) : Theme.dim; font.family: Theme.ui; font.pixelSize: 12.5 * win.s }
                }
                HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: win.act(modelData) }
            }
        }
    }
}
