import QtQuick
import Quickshell
import Quickshell.Wayland

// The right-click menu on an app, like Windows: in the PulseBar (taskbar) and in Grove (start menu).
// One copy for the whole shell; ShellState.showAppMenu(entry, wins, screen, x, y) opens it at a point on that screen.
PanelWindow {
    id: win
    readonly property var m: ShellState.appMenu        // { entry, wins, screen, x, y } or null
    visible: !!m
    screen: m && m.screen ? m.screen : null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-appmenu"
    WlrLayershell.keyboardFocus: m ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)

    function pinned(list) { return !!(m && m.entry) && list.indexOf(m.entry.id) >= 0 }
    function toggle(key) {   // key: "pinned" (taskbar) or "startPinned"
        const p = Prefs[key].slice(), at = p.indexOf(m.entry.id);
        if (at >= 0) p.splice(at, 1); else p.push(m.entry.id);
        Prefs[key] = p;
    }
    // what the menu shows: [icon, text, action]; "-" is a line
    readonly property var items: {
        if (!m || !m.entry) return [];
        const e = m.entry, wins = m.wins || [];
        if (Prefs.mac) {   // like the menu on a Mac's dock icon
            const mr = wins.map(t => ["openNew", t.title || e.name, () => Hypr.focus(t)]);
            if (mr.length) mr.push(["-"]);
            mr.push(["openNew", wins.length ? "New Window" : "Open", () => ShellState.launch(e)], ["-"],
                    [pinned(Prefs.pinned) ? "pinOff" : "pin", pinned(Prefs.pinned) ? "Remove from Dock" : "Keep in Dock", () => toggle("pinned")]);
            if (wins.length) mr.push(["-"], ["minimize", "Hide", () => { for (const t of wins) Hypr.minimize(t) }], ["close", "Quit", () => { for (const t of wins) Hypr.close(t) }]);
            return mr;
        }
        const r = [["openNew", wins.length ? "New window" : "Open", () => ShellState.launch(e)], ["-"],
            [pinned(Prefs.pinned) ? "pinOff" : "pin", pinned(Prefs.pinned) ? "Unpin from taskbar" : "Pin to taskbar", () => toggle("pinned")],
            [pinned(Prefs.startPinned) ? "pinOff" : "pin", pinned(Prefs.startPinned) ? "Unpin from Start" : "Pin to Start", () => toggle("startPinned")]];
        if (wins.length) r.push(["-"], ["close", wins.length > 1 ? "Close all windows" : "Close window", () => { for (const t of wins) Hypr.close(t) }]);
        return r;
    }
    function close() { ShellState.appMenu = null }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: win.close() }
    Item { focus: !!win.m; Keys.onEscapePressed: win.close() }

    Rectangle {
        id: menu
        width: 250 * win.s; height: col.implicitHeight + 12 * win.s; radius: 12 * win.s
        // at the pointer, kept on the screen (above the pointer when there is no room below, as in the taskbar)
        x: win.m ? Math.max(8, Math.min(win.m.x, win.width - width - 8)) : 0
        y: win.m ? (win.m.y + height + 8 > win.height ? Math.max(8, win.m.y - height) : win.m.y) : 0
        color: Qt.rgba(0.14, 0.14, 0.15, Prefs.reduceTransparency ? 1 : 0.94)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Column {
            id: col; anchors.centerIn: parent; width: parent.width - 12 * win.s
            Text {   // the app's name
                width: parent.width; leftPadding: 12 * win.s; topPadding: 6 * win.s; bottomPadding: 6 * win.s; elide: Text.ElideRight
                text: win.m && win.m.entry ? win.m.entry.name : ""; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * win.s; font.weight: Font.DemiBold
            }
            Repeater {
                model: win.items
                Item {
                    required property var modelData
                    width: col.width; height: modelData[0] === "-" ? 9 * win.s : 34 * win.s
                    Rectangle { visible: modelData[0] === "-"; anchors.centerIn: parent; width: parent.width - 16 * win.s; height: 1; color: Qt.rgba(1, 1, 1, 0.12) }
                    Rectangle {
                        visible: modelData[0] !== "-"; anchors.fill: parent; radius: 7 * win.s
                        color: mh.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter; x: 10 * win.s; spacing: 10 * win.s
                            Glyph { name: modelData[0]; font.pixelSize: 16 * win.s; color: Theme.dim }
                            Text { text: modelData[1] || ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13.5 * win.s }
                        }
                        HoverHandler { id: mh; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: { const f = modelData[2]; f(); win.close() } }   // f first: it reads the menu
                    }
                }
            }
        }
    }
}
