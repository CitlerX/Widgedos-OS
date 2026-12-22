import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking

// The macOS layout's menu bar: system menu, the app in front and its window menu on the left,
// status icons and the clock on the right. The Pulse Island sits in the middle as the notch.
PanelWindow {
    id: bar
    required property ShellScreen modelData
    screen: modelData
    visible: Prefs.showMenuBar
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    readonly property real h: Math.round(Theme.barH * s)
    anchors { top: true; left: true; right: true }
    implicitHeight: h + 300 * s        // room for the open menus
    exclusiveZone: Math.round(48 * s)   // the bar plus the island that floats over it, so apps start below both
    color: "transparent"
    // Overlay, so it can come down over a full-screen window like on macOS (the island, made after it, stays above it)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-menubar"
    mask: Region { item: strip; Region { item: menu.visible ? menu : null } Region { item: bar.fs ? hotArea : null } }

    // a full-screen window on this screen: the bar hides and comes down when the pointer reaches the top
    readonly property var ws: { const m = Hyprland.monitorFor(modelData); return m ? m.activeWorkspace : null }
    readonly property bool fs: !!ws && ws.hasFullscreen && ws.toplevels.values.some(t => ((t.lastIpcObject || {}).fullscreen | 0) & 2)
    // no background until a window reaches up to the bar, then glass (like macOS 26)
    readonly property bool touched: !!ws && ws.toplevels.values.some(t => { const o = t.lastIpcObject || {};
        return o.at && !Hypr.isMinimized(t) && o.at[1] - modelData.y < bar.h + 60 * s })
    readonly property bool shown: !fs || hot.hovered || stripHover.hovered || open !== ""
    Item { id: hotArea; anchors { top: parent.top; left: parent.left; right: parent.right } height: 2; HoverHandler { id: hot } }
    // an open menu closes on Esc or a click anywhere else, like every other menu
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    HyprlandFocusGrab { windows: [bar]; active: bar.open !== ""; onCleared: bar.open = "" }
    Item { focus: bar.open !== ""; Keys.onEscapePressed: bar.open = "" }

    readonly property var front: Hyprland.activeToplevel
    readonly property var frontEntry: front ? Hypr.entry(front) : null
    readonly property string frontName: frontEntry ? frontEntry.name : front ? (Hypr.appId(front) || "Desktop") : "Desktop"
    property string open: ""          // which menu is open: "system" | "app" | "window" | ""
    onFrontChanged: open = ""
    property real openX: 0
    function toggle(name, item) {
        if (open === name) { open = ""; return }
        open = name; openX = item.mapToItem(null, 0, 0).x;
    }
    readonly property var menus: ({
        system: [["about", "About This Computer", () => ShellState.openSettings("general")], ["-"],
                 ["cog", "System Settings…", () => ShellState.openSettings("general")], ["update", "Software Update…", () => ShellState.openSettings("update")], ["-"],
                 ["sleepMode", "Sleep", () => ShellState.run("systemctl suspend")], ["restart", "Restart…", () => ShellState.power("reboot")],
                 ["power", "Shut Down…", () => ShellState.power("poweroff")], ["-"],
                 ["lock", "Lock Screen", () => ShellState.run("widgdows-lock")], ["logout", "Log Out", () => Hypr.run("hl.dsp.exit()")]],
        app: [["about", "About " + bar.frontName, () => {
                  const e = bar.frontEntry;
                  Quickshell.execDetached(["zenity", "--info", "--no-markup", "--title", "About " + bar.frontName, "--text",
                      bar.frontName + (e && e.comment ? "\n\n" + e.comment : "") + "\n\nApp id: " + (Hypr.appId(bar.front) || "unknown")]);
              }], ["-"],
              ["minimize", "Hide " + bar.frontName, () => Hypr.minimize(bar.front)], ["-"],
              ["close", "Quit " + bar.frontName, () => { if (bar.front) Hypr.close(bar.front) }]],
        window: [["minimize", "Minimize", () => Hypr.minimize(bar.front)], ["fullscreen", "Full Screen", () => Hypr.run("hl.dsp.window.fullscreen()")],
                 ["dock", "Float or Tile", () => Hypr.run("hl.dsp.window.float({ action = \"toggle\" })")], ["-"],
                 ["grid", "Overview", () => ShellState.toggleOverview()], ["apps", "Show All Apps", () => ShellState.toggleGrove()], ["widgets", "Edit Widgets", () => Widgets.editing = true]]
    })

    // the bar itself
    Rectangle {
        id: strip
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: bar.shown ? 0 : -bar.h }
        Behavior on anchors.topMargin { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        height: bar.h
        HoverHandler { id: stripHover }
        color: bar.touched || bar.open !== "" ? Theme.glass : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        MouseArea { anchors.fill: parent; onClicked: bar.open = "" }

        component BarText: Text { color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * bar.s; verticalAlignment: Text.AlignVCenter }
        component Hit: Rectangle {
            id: hit
            property string menu: ""
            default property alias kids: row.data
            signal clicked()
            implicitWidth: row.implicitWidth + 18 * bar.s; height: bar.h - 6 * bar.s
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            radius: 6 * bar.s
            color: (menu !== "" && bar.open === menu) || hh.hovered ? Theme.fg(0.16) : "transparent"
            Row { id: row; anchors.centerIn: parent; spacing: 6 * bar.s }
            HoverHandler { id: hh; onHoveredChanged: if (hovered && bar.open !== "" && hit.menu !== "" && bar.open !== hit.menu) bar.toggle(hit.menu, hit) }
            TapHandler { onTapped: hit.menu !== "" ? bar.toggle(hit.menu, hit) : (bar.open = "", hit.clicked()) }
        }

        Row {
            anchors { left: parent.left; leftMargin: 10 * bar.s; verticalCenter: parent.verticalCenter }
            spacing: 2 * bar.s
            Hit {
                menu: "system"
                Grid {   // the Widgdows mark: four rounded squares
                    columns: 2; spacing: 2 * bar.s; anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: 4; Rectangle { width: 6 * bar.s; height: width; radius: 1.8 * bar.s; color: Theme.text } }
                }
            }
            Hit { menu: "app"; BarText { text: bar.frontName; font.weight: Font.DemiBold } }
            Hit { menu: "window"; BarText { text: "Window" } }
            Hit { onClicked: ShellState.toggleGrove(); BarText { text: "Apps" } }
            Hit { onClicked: ShellState.run("nautilus"); BarText { text: "Files" } }
        }

        Row {
            anchors { right: parent.right; rightMargin: 10 * bar.s; verticalCenter: parent.verticalCenter }
            spacing: 2 * bar.s
            Hit { visible: Player.playing; onClicked: ShellState.islandOpen = !ShellState.islandOpen; Glyph { name: "pause"; font.pixelSize: 15 * bar.s } }
            Hit { onClicked: Sys.nextLayout(); BarText { text: Sys.layout; font.weight: Font.DemiBold } }
            Hit {
                visible: Sys.hasBattery; onClicked: ShellState.openSettings("battery")
                BarText { text: Math.round(Sys.battery * 100) + "%" }
                Glyph { name: Sys.charging ? "charging" : "battery"; font.pixelSize: 17 * bar.s }
            }
            Hit { onClicked: ShellState.openSettings("wifi"); Glyph { name: Net.barIcon; font.pixelSize: 16 * bar.s; color: Theme.text } }
            Hit {   // Control Center: a popover under this icon
                onClicked: ShellState.toggleControls()
                Glyph { name: "controls"; font.pixelSize: 16 * bar.s; color: Theme.text }
            }
            Hit {   // the clock; a dot while there are notifications you haven't seen
                onClicked: { Notifs.unread = 0; ShellState.toggleControls() }
                SystemClock { id: clk; precision: SystemClock.Minutes }
                Rectangle { visible: Notifs.unread > 0; anchors.verticalCenter: parent.verticalCenter; width: 6 * bar.s; height: width; radius: width / 2; color: Theme.accent }
                BarText { text: Qt.formatDateTime(clk.date, Prefs.clock24 ? "ddd d MMM  HH:mm" : "ddd d MMM  h:mm AP"); font.features: { "tnum": 1 } }
            }
        }
    }

    // an open menu
    Rectangle {
        id: menu
        visible: bar.open !== ""
        x: Math.min(bar.openX, bar.width - width - 8 * bar.s); y: bar.h + 2 * bar.s
        width: 250 * bar.s; height: mcol.implicitHeight + 10 * bar.s; radius: Theme.r.menu * bar.s
        color: Theme.a(Theme.glassSolid, Prefs.reduceTransparency ? 1 : 0.96)
        border.width: 1; border.color: Theme.edge
        Column {
            id: mcol; anchors.centerIn: parent; width: parent.width - 10 * bar.s
            Repeater {
                model: bar.open ? bar.menus[bar.open] : []
                Item {
                    required property var modelData
                    width: mcol.width; height: modelData[0] === "-" ? 9 * bar.s : 24 * bar.s
                    Rectangle { visible: modelData[0] === "-"; anchors.centerIn: parent; width: parent.width - 16 * bar.s; height: 1; color: Theme.fg(0.12) }
                    Rectangle {
                        visible: modelData[0] !== "-"; anchors.fill: parent; radius: Theme.r.row * bar.s
                        color: mh.hovered ? Theme.accent : "transparent"
                        Text { x: 10 * bar.s; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] || ""; color: mh.hovered ? "white" : Theme.text; font.family: Theme.ui; font.pixelSize: 13 * bar.s }
                        HoverHandler { id: mh }
                        TapHandler { onTapped: { const f = modelData[2]; bar.open = ""; f() } }
                    }
                }
            }
        }
    }
}
