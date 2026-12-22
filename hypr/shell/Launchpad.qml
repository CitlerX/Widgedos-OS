import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Apps, the macOS layout's launcher (Super, the dock's apps button): every app as a big icon on full-screen pages
// over the blurred desktop. Type to filter, scroll or swipe for the next page, Esc or a click on empty space closes.
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.launchpadOpen || hideLater.running
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-launchpad"
    WlrLayershell.keyboardFocus: ShellState.launchpadOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    readonly property var apps: (DesktopEntries.applications ? DesktopEntries.applications.values : [])
        .filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var shown: field.text.trim() ? Find.search(field.text, apps) : apps
    readonly property int cols: Math.max(4, Math.min(7, Math.floor((width - 160 * s) / (150 * s))))
    readonly property int rows: Math.max(2, Math.min(5, Math.floor((height - 260 * s) / (150 * s))))
    readonly property int per: cols * rows
    readonly property var pages: { const p = []; for (let i = 0; i < shown.length; i += per) p.push(shown.slice(i, i + per)); return p.length ? p : [[]] }

    Timer { id: hideLater; interval: 220 }
    Connections {
        target: ShellState
        function onLaunchpadOpenChanged() {
            if (ShellState.launchpadOpen) { field.text = ""; pager.currentIndex = 0; pager.positionViewAtBeginning(); field.forceActiveFocus() }
            else hideLater.restart()
        }
    }
    function launch(e) { ShellState.launch(e) }

    Item {
        id: all
        anchors.fill: parent
        opacity: ShellState.launchpadOpen ? 1 : 0
        scale: ShellState.launchpadOpen ? 1 : 1.08
        Behavior on opacity { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        Behavior on scale { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }

        Rectangle {
            anchors.fill: parent; color: Qt.rgba(0.02, 0.02, 0.04, Prefs.reduceTransparency ? 0.94 : 0.45)
            MouseArea { anchors.fill: parent; onClicked: ShellState.launchpadOpen = false }
        }

        // search
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: 46 * win.s
            width: 260 * win.s; height: 34 * win.s; radius: 9 * win.s
            color: Qt.rgba(1, 1, 1, 0.12); border.width: 1; border.color: Qt.rgba(1, 1, 1, field.activeFocus ? 0.3 : 0.16)
            Glyph { x: 10 * win.s; anchors.verticalCenter: parent.verticalCenter; name: "search"; font.pixelSize: 17 * win.s; color: Qt.rgba(1, 1, 1, 0.6) }
            TextInput {
                id: field
                anchors.fill: parent; anchors.leftMargin: 34 * win.s; anchors.rightMargin: 10 * win.s
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 14.5 * win.s; selectionColor: Theme.accent
                onTextChanged: pager.currentIndex = 0
                Keys.onEscapePressed: { if (text) text = ""; else ShellState.launchpadOpen = false }
                Keys.onReturnPressed: { if (win.shown.length) win.launch(win.shown[0]) }
                Keys.onEnterPressed: { if (win.shown.length) win.launch(win.shown[0]) }
                Keys.onRightPressed: pager.incrementCurrentIndex()
                Keys.onLeftPressed: pager.decrementCurrentIndex()
                Text { visible: !field.text; anchors.verticalCenter: parent.verticalCenter; text: "Search"; color: Qt.rgba(1, 1, 1, 0.6); font: field.font }
            }
        }

        // the pages
        ListView {
            id: pager
            anchors { fill: parent; topMargin: 120 * win.s; bottomMargin: 160 * win.s }
            orientation: ListView.Horizontal; snapMode: ListView.SnapOneItem; highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: 320; boundsBehavior: Flickable.StopAtBounds; clip: false
            model: win.pages
            // the mouse wheel (or two fingers) turns the page, like the arrow keys
            WheelHandler {
                property real acc: 0
                onWheel: e => {
                    acc += (e.angleDelta.y || -e.angleDelta.x);
                    if (acc <= -120) { pager.incrementCurrentIndex(); acc = 0 } else if (acc >= 120) { pager.decrementCurrentIndex(); acc = 0 }
                }
            }
            delegate: Item {
                id: page
                required property var modelData
                width: pager.width; height: pager.height
                MouseArea { anchors.fill: parent; onClicked: ShellState.launchpadOpen = false }
                Grid {
                    anchors.centerIn: parent
                    columns: win.cols
                    Repeater {
                        model: page.modelData
                        Item {
                            id: tile
                            required property var modelData
                            width: (pager.width - 160 * win.s) / win.cols; height: (pager.height - 20 * win.s) / win.rows
                            IconImage {
                                id: icon
                                anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - height - 30 * win.s) / 2
                                width: 92 * win.s; height: width; asynchronous: true
                                source: Quickshell.iconPath(tile.modelData.icon, "application-x-executable")
                                scale: tap.pressed ? 0.88 : (h.hovered ? 1.05 : 1)
                                Behavior on scale { NumberAnimation { duration: 110 } }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter; anchors.top: icon.bottom; anchors.topMargin: 8 * win.s
                                width: parent.width - 12 * win.s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                text: tile.modelData.name; color: "white"; font.family: Theme.ui; font.pixelSize: 13.5 * win.s
                                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                            HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
                            TapHandler { id: tap; onTapped: win.launch(tile.modelData) }
                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: (p, b) => ShellState.showAppMenu(tile.modelData, Hypr.windows.filter(t => Hypr.entry(t) === tile.modelData), tile, p.position.x, p.position.y, win.screen, 0)
                            }
                        }
                    }
                }
            }
        }
        Text {
            visible: win.shown.length === 0; anchors.centerIn: parent
            text: "No Results"; color: Qt.rgba(1, 1, 1, 0.6); font.family: Theme.ui; font.pixelSize: 22 * win.s
        }

        // page dots
        Row {
            visible: win.pages.length > 1
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 128 * win.s
            spacing: 10 * win.s
            Repeater {
                model: win.pages.length
                Rectangle {
                    required property int index
                    width: 8 * win.s; height: width; radius: width / 2
                    color: index === pager.currentIndex ? "white" : Qt.rgba(1, 1, 1, 0.35)
                    TapHandler { onTapped: pager.currentIndex = parent.index }
                }
            }
        }
    }
}
