import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Apps (Super, the dock's Apps icon): a 720 x 520 panel that grows out of the dock, with a search field and
// categories. Only the panel is a window: the rest of the screen stays live, and a click there closes it.
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.launchpadOpen || panel.opacity > 0
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    readonly property real pad: 36 * s           // room for the shadow
    anchors { bottom: true }
    margins.bottom: (64 * Prefs.dockScale + 8) * s - pad + 10 * s   // just above the dock
    implicitWidth: panel.width + 2 * pad; implicitHeight: panel.height + 2 * pad
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-launchpad"
    WlrLayershell.keyboardFocus: ShellState.launchpadOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // (paused while an app's right-click menu is open, which is a window of its own)
    HyprlandFocusGrab { active: ShellState.launchpadOpen && !ShellState.appMenu; windows: [win]; onCleared: if (!ShellState.appMenu) ShellState.closePopover("launchpad") }

    readonly property var apps: (DesktopEntries.applications ? DesktopEntries.applications.values : [])
        .filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    // categories from the apps' own desktop files
    readonly property var groups: [["All", []], ["Internet", ["Network", "WebBrowser", "Email", "Chat"]], ["Office", ["Office"]],
        ["Graphics", ["Graphics"]], ["Music & Video", ["AudioVideo", "Audio", "Video"]], ["Games", ["Game"]],
        ["Development", ["Development"]], ["Utilities", ["Utility", "Accessories"]], ["System", ["System", "Settings"]]]
    property int group: 0
    function inGroup(e, g) { return g === 0 || (e.categories || []).some(c => groups[g][1].indexOf(c) >= 0) }
    readonly property var shown: field.text.trim() ? Find.search(field.text, apps) : apps.filter(e => inGroup(e, group))
    property int sel: 0

    Connections {
        target: ShellState
        function onLaunchpadOpenChanged() { if (ShellState.launchpadOpen) { field.text = ""; win.group = 0; win.sel = 0; grid.positionViewAtBeginning(); field.forceActiveFocus() } }
    }
    function launch(e) { ShellState.launch(e) }

    Item {
        id: panel
        x: win.pad; y: win.pad
        width: 720 * win.s; height: 520 * win.s
        opacity: ShellState.launchpadOpen ? 1 : 0
        scale: ShellState.launchpadOpen || opacity > 0 ? 1 : 0.96
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: ShellState.launchpadOpen ? Theme.dur : Theme.popOut; easing.type: Theme.ease } }
        Behavior on scale { enabled: ShellState.launchpadOpen; NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        GlassPanel { anchors.fill: parent; radius: Theme.r.popover * win.s; shadow: true }

        // search
        Rectangle {
            id: box
            x: 12 * win.s; y: 12 * win.s; width: parent.width - 24 * win.s; height: 32 * win.s; radius: Theme.r.button * win.s
            color: Theme.tile; border.width: field.activeFocus ? 2 : 0; border.color: Theme.a(Theme.accent, 0.6)
            Glyph { x: 10 * win.s; anchors.verticalCenter: parent.verticalCenter; name: "search"; font.pixelSize: 16 * win.s; color: Theme.dim }
            TextInput {
                id: field
                anchors.fill: parent; anchors.leftMargin: 34 * win.s; anchors.rightMargin: 10 * win.s
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s; selectionColor: Theme.accent
                onTextChanged: win.sel = 0
                Keys.onEscapePressed: { if (text) text = ""; else ShellState.launchpadOpen = false }
                Keys.onReturnPressed: { if (win.shown.length) win.launch(win.shown[win.sel]) }
                Keys.onEnterPressed: { if (win.shown.length) win.launch(win.shown[win.sel]) }
                Keys.onRightPressed: win.sel = Math.min(win.shown.length - 1, win.sel + 1)
                Keys.onLeftPressed: win.sel = Math.max(0, win.sel - 1)
                Keys.onDownPressed: win.sel = Math.min(win.shown.length - 1, win.sel + grid.cols)
                Keys.onUpPressed: win.sel = Math.max(0, win.sel - grid.cols)
                Text { visible: !field.text; anchors.verticalCenter: parent.verticalCenter; text: "Search apps"; color: Theme.faint; font: field.font }
            }
        }

        // categories
        Column {
            id: side
            x: 12 * win.s; y: box.y + box.height + 12 * win.s; width: 160 * win.s
            visible: !field.text.trim()
            Repeater {
                model: win.groups
                Rectangle {
                    required property var modelData
                    required property int index
                    width: side.width; height: 28 * win.s; radius: Theme.r.row * win.s
                    color: win.group === index ? Theme.a(Theme.accent, 0.9) : (gh.hovered ? Theme.hover : "transparent")
                    Text {
                        x: 10 * win.s; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]
                        color: win.group === index ? "white" : Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s
                    }
                    HoverHandler { id: gh }
                    TapHandler { onTapped: { win.group = index; win.sel = 0; grid.positionViewAtBeginning() } }
                }
            }
        }

        // the apps
        GridView {
            id: grid
            readonly property int cols: Math.max(1, Math.floor(width / cellWidth))
            anchors { left: side.visible ? side.right : parent.left; right: parent.right; top: side.top; bottom: parent.bottom; margins: 12 * win.s; topMargin: 0 }
            cellWidth: 104 * win.s; cellHeight: 100 * win.s
            clip: true; boundsBehavior: Flickable.StopAtBounds
            model: win.shown
            currentIndex: win.sel
            delegate: Item {
                id: tile
                required property var modelData
                required property int index
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3 * win.s; radius: Theme.r.tile * win.s
                    color: tile.index === win.sel && field.text.trim() ? Theme.a(Theme.accent, 0.35) : (h.hovered ? Theme.hover : "transparent")
                }
                IconImage {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter; y: 12 * win.s
                    width: 52 * win.s; height: width; asynchronous: true
                    source: Quickshell.iconPath(tile.modelData.icon, "application-x-executable")
                    scale: tap.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast } }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.top: icon.bottom; anchors.topMargin: 6 * win.s
                    width: parent.width - 10 * win.s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    text: tile.modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 11 * win.s
                }
                HoverHandler { id: h }
                TapHandler { id: tap; onTapped: win.launch(tile.modelData) }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: (p, b) => ShellState.showAppMenu(tile.modelData, Hypr.windows.filter(t => Hypr.entry(t) === tile.modelData), tile, p.position.x, p.position.y, win.screen,
                        win.screen.height - win.margins.bottom - win.height, (win.screen.width - win.width) / 2)
                }
            }
        }
        Text {
            visible: win.shown.length === 0; anchors.centerIn: grid
            text: "No Results"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 15 * win.s; font.weight: Font.DemiBold
        }
    }
}
