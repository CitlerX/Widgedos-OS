import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// The app switcher: hold Super and press Tab (Shift+Tab goes back). The open apps in a row, the one you used
// last first; letting go of Super brings the picked app to the front.
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.switcherOpen
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    readonly property real pad: 36 * s           // room for the shadow; no anchors: the window sits in the middle
    implicitWidth: panel.width + 2 * pad; implicitHeight: panel.height + 2 * pad
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-switcher"
    WlrLayershell.keyboardFocus: ShellState.switcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    // one entry per app: { entry, wins (most recent first) }, the app used last first
    property var apps: []
    property double releasedAt: 0     // Super let go while the switcher was closed
    function collect() {
        const byApp = {}, order = [];
        const ws = Hypr.windows.slice().sort((a, b) => ((a.lastIpcObject || {}).focusHistoryID ?? 99) - ((b.lastIpcObject || {}).focusHistoryID ?? 99));
        for (const t of ws) {
            const id = Hypr.appId(t) || t.title;
            if (!byApp[id]) { byApp[id] = { entry: Hypr.entry(t), name: "", wins: [] }; order.push(id) }
            byApp[id].wins.push(t);
            if (!byApp[id].name) byApp[id].name = byApp[id].entry ? byApp[id].entry.name : (t.title || id);
        }
        return order.map(id => byApp[id]);
    }
    // Super+Tab: open on the app before this one, or move on
    function step(d) {
        if (!ShellState.switcherOpen) {
            apps = collect();
            if (apps.length < 1) return;
            ShellState.closeAll();
            ShellState.switcherIdx = apps.length > 1 ? (d > 0 ? 1 : apps.length - 1) : 0;
            ShellState.switcherOpen = true;
            keys.forceActiveFocus();
            // a very quick Super+Tab: the messages come from separate processes, and "let go" overtook "Tab"
            if (Date.now() - releasedAt < 250) commit();
            return;
        }
        ShellState.switcherIdx = (ShellState.switcherIdx + d + apps.length) % apps.length;
    }
    function commit() {
        if (!ShellState.switcherOpen) { releasedAt = Date.now(); return }
        const a = apps[ShellState.switcherIdx];
        ShellState.switcherOpen = false;
        ShellState.switchedAt = Date.now();
        if (a && a.wins.length) Hypr.focusSoon(a.wins[0]);
    }
    function cancel() { ShellState.switcherOpen = false; ShellState.switchedAt = Date.now() }

    Item {
        id: keys
        focus: true
        // letting go of Super picks the app (Hyprland's Super+Tab binding moves on, see hyprland.lua)
        Keys.onReleased: e => { if (e.key === Qt.Key_Super_L || e.key === Qt.Key_Super_R || e.key === Qt.Key_Meta) win.commit() }
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) win.cancel();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.commit();
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) win.step(1);
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) win.step(-1);
            else if (e.key === Qt.Key_Q && ShellState.switcherOpen) { const a = win.apps[ShellState.switcherIdx]; if (a) for (const t of a.wins) Hypr.close(t); win.cancel() }
        }
    }
    HyprlandFocusGrab { active: ShellState.switcherOpen; windows: [win]; onCleared: win.cancel() }

    Item {
        id: panel
        x: win.pad; y: win.pad
        readonly property real cell: 112 * win.s
        width: Math.min((win.screen ? win.screen.width : 1920) - 80 * win.s, row.implicitWidth + 32 * win.s)
        height: cell + 62 * win.s
        GlassPanel { anchors.fill: parent; radius: Theme.r.popover * win.s; shadow: true }
        MouseArea { anchors.fill: parent }
        Row {
            id: row
            anchors.horizontalCenter: parent.horizontalCenter; y: 16 * win.s
            Repeater {
                model: ShellState.switcherOpen ? win.apps : []
                Item {
                    id: cellItem
                    required property var modelData
                    required property int index
                    readonly property bool cur: index === ShellState.switcherIdx
                    width: panel.cell; height: panel.cell
                    Rectangle { anchors.fill: parent; anchors.margins: 4 * win.s; radius: 22 * win.s; color: Theme.fg(cellItem.cur ? 0.18 : 0) }
                    IconImage {
                        anchors.centerIn: parent; width: 84 * win.s; height: width; asynchronous: true
                        source: Quickshell.iconPath(cellItem.modelData.entry ? cellItem.modelData.entry.icon : "", "application-x-executable")
                    }
                    // a dot per extra window
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 6 * win.s
                        spacing: 3 * win.s; visible: cellItem.modelData.wins.length > 1
                        Repeater { model: Math.min(4, cellItem.modelData.wins.length); Rectangle { width: 4 * win.s; height: width; radius: width / 2; color: Theme.dim } }
                    }
                    HoverHandler { id: h }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton
                        property point first: Qt.point(-1, -1)
                        onEntered: first = Qt.point(mouseX, mouseY)
                        onPositionChanged: if (Math.abs(mouseX - first.x) + Math.abs(mouseY - first.y) > 4) ShellState.switcherIdx = cellItem.index
                    }
                    TapHandler { onTapped: { ShellState.switcherIdx = cellItem.index; win.commit() } }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 * win.s
            width: parent.width - 30 * win.s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: { const a = win.apps[ShellState.switcherIdx]; return a ? a.name : "" }
            color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s; font.weight: Font.DemiBold
        }
    }
}
