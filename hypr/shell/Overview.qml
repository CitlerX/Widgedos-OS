import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Overview (Super+Up, F3): every window on this desktop spread out side by side as a live picture,
// the desktops in a row at the top. Click a window to go to it, drag it onto a desktop to move it there.
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.overviewOpen || hideLater.running
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-overview"
    WlrLayershell.keyboardFocus: ShellState.overviewOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    // spread: the windows have flown to their places (they start where they really are, and fly back on close)
    property bool spread: false
    Timer { id: spreadLater; interval: 30; onTriggered: win.spread = true }
    Timer { id: hideLater; interval: 280 }
    Connections {
        target: ShellState
        function onOverviewOpenChanged() {
            if (ShellState.overviewOpen) { Hyprland.refreshToplevels(); win.spread = false; spreadLater.restart(); keys.forceActiveFocus() }
            else { win.spread = false; hideLater.restart() }
        }
    }
    function close() { ShellState.overviewOpen = false }
    function go(t) { close(); Hypr.focusSoon(t) }

    readonly property int wsId: mon && mon.activeWorkspace ? mon.activeWorkspace.id : 1
    readonly property var desks: {
        const l = (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).map(w => w.id);
        if (l.indexOf(wsId) < 0 && wsId > 0) l.push(wsId);
        return l.sort((a, b) => a - b);
    }
    function onDesk(id) { return Hypr.windows.filter(t => t.workspace && t.workspace.id === id) }
    readonly property var wins: onDesk(wsId)
    function geo(t) {   // where the window is on this screen: [x, y, w, h]
        const o = t.lastIpcObject || {}, at = o.at || [0, 0], sz = o.size || [800, 600];
        return [at[0] - (mon ? mon.x : 0), at[1] - (mon ? mon.y : 0), Math.max(1, sz[0]), Math.max(1, sz[1])];
    }

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: win.close()
        Keys.onReturnPressed: { if (win.wins.length) win.go(win.wins[0]) }
    }

    // the wallpaper, sharp and undimmed, over the real windows (only the window pictures move); a click on it goes back
    // (a Wallpaper Engine wallpaper can't be copied here: the desktop's own colour then)
    Rectangle {
        anchors.fill: parent
        color: Theme.window
        Image { anchors.fill: parent; source: Walls.path; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(win.width, win.height) }
        opacity: win.spread ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        MouseArea { anchors.fill: parent; onClicked: win.close() }
    }

    // the desktops
    Row {
        id: strip
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.spread ? 20 * win.s : -height - 10
        Behavior on y { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        spacing: 16 * win.s
        Repeater {
            model: win.desks
            Item {
                id: desk
                required property int modelData
                readonly property bool here: modelData === win.wsId
                readonly property bool target: drag.overDesk === modelData
                width: 176 * win.s; height: pic.height + 26 * win.s
                Rectangle {
                    id: pic
                    width: parent.width; height: width * (win.height / Math.max(1, win.width)); radius: 10 * win.s
                    color: Theme.fg(dh.hovered || desk.target ? 0.20 : 0.10)
                    border.width: desk.here || desk.target ? 2 : 1
                    border.color: desk.here || desk.target ? Theme.accent : Theme.fg(0.18)
                    clip: true
                    // its windows as small shapes
                    Repeater {
                        model: win.onDesk(desk.modelData)
                        Rectangle {
                            required property var modelData
                            readonly property var g: win.geo(modelData)
                            readonly property real k: pic.width / Math.max(1, win.width)
                            x: g[0] * k; y: g[1] * k; width: g[2] * k; height: g[3] * k
                            radius: 3 * win.s; color: Theme.fg(0.22); border.width: 1; border.color: Theme.fg(0.3)
                            IconImage {
                                anchors.centerIn: parent; width: Math.min(parent.width, parent.height, 22 * win.s) * 0.8; height: width
                                source: { const e = Hypr.entry(parent.modelData); return Quickshell.iconPath(e ? e.icon : "", "application-x-executable") }
                            }
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
                    text: "Desktop " + desk.modelData; color: "white"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.3); font.family: Theme.ui; font.pixelSize: 12.5 * win.s
                    font.weight: desk.here ? Font.DemiBold : Font.Normal
                }
                HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { win.close(); Hypr.run(`hl.dsp.focus({ workspace = ${desk.modelData} })`) } }
            }
        }
        // a new desktop
        Rectangle {
            width: 56 * win.s; height: 176 * win.s * (win.height / Math.max(1, win.width)); radius: 10 * win.s
            color: Theme.fg(ph.hovered ? 0.20 : 0.10); border.width: 1
            readonly property int modelData: Math.max(0, ...win.desks) + 1   // a window dropped here moves to a new desktop
            border.color: drag.overDesk === modelData ? Theme.accent : Theme.fg(0.18)
            Glyph { anchors.centerIn: parent; name: "plus"; font.pixelSize: 24 * win.s }
            HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { win.close(); Hypr.run(`hl.dsp.focus({ workspace = ${Math.max(0, ...win.desks) + 1} })`) } }
        }
    }

    // the windows, laid out in a grid that keeps their shapes
    Item {
        id: area
        anchors { fill: parent; topMargin: strip.height + 60 * win.s; leftMargin: 50 * win.s; rightMargin: 50 * win.s; bottomMargin: 50 * win.s }
        readonly property int n: win.wins.length
        readonly property int cols: Math.max(1, Math.ceil(Math.sqrt(n * (width / Math.max(1, height)) / 1.5)))
        readonly property int rows: Math.max(1, Math.ceil(n / cols))
        readonly property real cw: width / cols
        readonly property real ch: height / rows

        Text {
            visible: area.n === 0 && win.spread
            anchors.centerIn: parent
            text: "No windows on this desktop"; color: "white"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.3); font.family: Theme.ui; font.pixelSize: 18 * win.s
        }

        Repeater {
            model: win.wins
            Item {
                id: tile
                required property var modelData
                required property int index
                readonly property var g: win.geo(modelData)
                // its cell (the last row is centred)
                readonly property int r: Math.floor(index / area.cols)
                readonly property int inRow: r === area.rows - 1 ? area.n - r * area.cols : area.cols
                readonly property real k: Math.min(1, (area.cw * 0.88) / g[2], (area.ch * 0.80) / g[3])
                readonly property real gx: (area.width - inRow * area.cw) / 2 + (index % area.cols + 0.5) * area.cw - g[2] * k / 2
                readonly property real gy: (r + 0.46) * area.ch - g[3] * k / 2
                readonly property bool held: dragger.active
                x: win.spread ? gx : g[0] - area.x
                y: win.spread ? gy : g[1] - area.y
                // back in its place once let go (the handler keeps its last translation; tested in VMware)
                transform: Translate { x: dragger.active ? dragger.activeTranslation.x : 0; y: dragger.active ? dragger.activeTranslation.y : 0 }
                width: win.spread ? g[2] * k : g[2]
                height: win.spread ? g[3] * k : g[3]
                z: held ? 10 : 1
                Behavior on x { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
                Behavior on y { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
                Behavior on width { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
                Behavior on height { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
                scale: th.hovered && !held ? 1.03 : (held ? 0.6 : 1)
                Behavior on scale { NumberAnimation { duration: 140 } }

                ClippingRectangle {
                    anchors.fill: parent; radius: 12 * win.s; color: Theme.fg(0.08)
                    border.width: th.hovered ? 3 : 0; border.color: Theme.accent
                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: win.visible ? tile.modelData.wayland : null
                        live: true
                        constraintSize: Qt.size(width, height)
                    }
                }
                // app icon and the window's name under it
                IconImage {
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.bottom
                    width: 44 * win.s; height: width; opacity: win.spread ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
                    source: { const e = Hypr.entry(tile.modelData); return Quickshell.iconPath(e ? e.icon : "", "application-x-executable") }
                }
                Rectangle {
                    visible: th.hovered && !tile.held
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.bottom; anchors.topMargin: 26 * win.s
                    width: Math.min(name.implicitWidth + 20 * win.s, tile.width + 40 * win.s); height: 26 * win.s; radius: height / 2
                    color: Theme.a(Theme.glassSolid, 0.94)
                    Text { id: name; anchors.centerIn: parent; width: parent.width - 20 * win.s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                           text: tile.modelData.title || ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 12.5 * win.s }
                }
                // close button (top left, like the window's own)
                Rectangle {
                    visible: th.hovered && !tile.held
                    x: -8 * win.s; y: -8 * win.s; width: 24 * win.s; height: width; radius: width / 2
                    color: closeH.hovered ? "#ff5f57" : Theme.glassSolid; border.width: 1; border.color: Theme.fg(0.25)
                    Glyph { anchors.centerIn: parent; name: "close"; font.pixelSize: 14 * win.s }
                    HoverHandler { id: closeH; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Hypr.close(tile.modelData) }
                }
                HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: win.go(tile.modelData) }
                TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Hypr.close(tile.modelData) }
                DragHandler {
                    id: dragger
                    target: null
                    onActiveChanged: {
                        if (active) return;
                        const d = drag.overDesk;
                        drag.overDesk = -1;
                        if (d > 0 && d !== win.wsId)
                        { Hypr.run(`hl.dsp.window.move({ workspace = ${d}, window = ${Hypr.q(Hypr.sel(tile.modelData))}, follow = false })`); Hyprland.refreshToplevels() }
                    }
                    onCentroidChanged: if (active) drag.find(centroid.scenePosition)
                }
            }
        }
    }

    // which desktop a dragged window is over
    QtObject {
        id: drag
        property int overDesk: -1
        function find(p) {
            for (let i = 0; i < strip.children.length; i++) {
                const c = strip.children[i];
                if (c.modelData === undefined) continue;
                const q = c.mapFromItem(null, p.x, p.y);
                if (q.x >= 0 && q.y >= 0 && q.x <= c.width && q.y <= c.height) { overDesk = c.modelData; return }
            }
            overDesk = -1;
        }
    }
}
