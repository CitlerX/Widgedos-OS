import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

// App launcher: Super key or the grid button in the dock. Type to search, Enter starts the first app.
PanelWindow {
    id: win
    visible: ShellState.launcherOpen
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: Qt.rgba(0, 0, 0, 0.45)

    readonly property var apps: {
        const q = search.text.toLowerCase().trim();
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay && (!q || a.name.toLowerCase().includes(q) || (a.genericName || "").toLowerCase().includes(q)))
            .sort((a, b) => a.name.localeCompare(b.name));
    }
    function launch(a) { if (a) { a.execute(); ShellState.launcherOpen = false } }
    onVisibleChanged: if (visible) { search.text = ""; search.forceActiveFocus() }

    MouseArea { anchors.fill: parent; onClicked: ShellState.launcherOpen = false }
    Rectangle {
        anchors.centerIn: parent
        width: 860 * win.s; height: 620 * win.s
        radius: 34 * win.s
        color: "transparent"
        GlassPanel { anchors.fill: parent; radius: parent.radius; bezel: 34 * win.s; fill: 0.42; tint: 0.04 }
        MouseArea { anchors.fill: parent }   // clicks inside do not close it
        Column {
            anchors.fill: parent; anchors.margins: 28 * win.s
            spacing: 22 * win.s
            Rectangle {
                width: parent.width; height: 58 * win.s; radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.07); border.width: 1; border.color: Theme.line
                Glyph { id: sg; name: "search"; font.pixelSize: 24 * win.s; color: Theme.dim; anchors.left: parent.left; anchors.leftMargin: 22 * win.s; anchors.verticalCenter: parent.verticalCenter }
                TextField {
                    id: search
                    anchors.left: sg.right; anchors.leftMargin: 12 * win.s; anchors.right: parent.right; anchors.rightMargin: 20 * win.s
                    anchors.verticalCenter: parent.verticalCenter
                    placeholderText: "Search apps"
                    color: Theme.text; placeholderTextColor: Theme.dim
                    font.family: Theme.ui; font.pixelSize: 21 * win.s
                    background: null
                    Keys.onEscapePressed: ShellState.launcherOpen = false
                    Keys.onReturnPressed: win.launch(win.apps[0])
                }
            }
            GridView {
                id: grid
                width: parent.width; height: parent.height - 80 * win.s
                clip: true
                cellWidth: width / 6; cellHeight: 132 * win.s
                model: win.apps
                delegate: Item {
                    required property var modelData
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 6 * win.s; radius: 22 * win.s
                        color: ah.hovered ? Qt.rgba(1, 1, 1, 0.09) : "transparent"
                    }
                    Column {
                        anchors.centerIn: parent; spacing: 10 * win.s
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 56 * win.s; height: width; sourceSize.width: 128; sourceSize.height: 128
                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        }
                        Text {
                            width: grid.cellWidth - 16 * win.s; horizontalAlignment: Text.AlignHCenter
                            text: modelData.name; elide: Text.ElideRight
                            color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * win.s
                        }
                    }
                    HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: win.launch(modelData) }
                }
            }
        }
    }
}
