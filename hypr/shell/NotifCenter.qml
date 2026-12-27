import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// Notification Center: a popover under the clock with your notifications, newest first. Click one to open it,
// × to dismiss it; a click anywhere else closes the popover (Hyprland focus grab).
PanelWindow {
    id: win
    readonly property var mon: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(x => mon && x.name === mon.name) || null
    visible: ShellState.notesOpen || panel.opacity > 0
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    readonly property real pad: 36 * s
    anchors { top: true; right: true }
    margins.top: Math.round(Theme.barH * s)
    implicitWidth: panel.width + pad + 8 * s; implicitHeight: panel.height + pad + 6 * s
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-notes"
    WlrLayershell.keyboardFocus: ShellState.notesOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    HyprlandFocusGrab { active: ShellState.notesOpen; windows: [win]; onCleared: ShellState.closePopover("notes") }
    readonly property var list: Notifs.list.slice().reverse()

    Item {
        id: panel
        x: win.pad; y: 6 * win.s
        width: 360 * win.s
        height: Math.min(col.implicitHeight, 640 * win.s) + 24 * win.s
        opacity: ShellState.notesOpen ? 1 : 0
        scale: ShellState.notesOpen || opacity > 0 ? 1 : 0.96
        transformOrigin: Item.TopRight
        Behavior on opacity { NumberAnimation { duration: ShellState.notesOpen ? Theme.dur : Theme.popOut; easing.type: Theme.ease } }
        Behavior on scale { enabled: ShellState.notesOpen; NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        GlassPanel { anchors.fill: parent; radius: Theme.r.popover * win.s; shadow: true }
        focus: ShellState.notesOpen
        Keys.onEscapePressed: ShellState.notesOpen = false

        Flickable {
            anchors.fill: parent; anchors.margins: 12 * win.s
            contentHeight: col.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: col
                width: parent.width; spacing: 8 * win.s
                RowLayout {
                    Layout.fillWidth: true; Layout.leftMargin: 4 * win.s; Layout.rightMargin: 4 * win.s
                    Text { text: "Notifications"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * win.s; font.weight: Font.DemiBold }
                    Item { Layout.fillWidth: true }
                    Text {
                        visible: win.list.length > 0; text: "Clear All"; color: Theme.accent; font.family: Theme.ui; font.pixelSize: 13 * win.s
                        TapHandler { onTapped: Notifs.clearAll() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
                Text {
                    visible: win.list.length === 0; Layout.fillWidth: true; Layout.topMargin: 18 * win.s; Layout.bottomMargin: 18 * win.s
                    horizontalAlignment: Text.AlignHCenter; text: "No Notifications"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 13 * win.s
                }
                Repeater {
                    model: win.list
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; implicitHeight: row.implicitHeight + 20 * win.s; radius: Theme.r.tile * win.s
                        color: nh.hovered ? Theme.hover : Theme.tile
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        RowLayout {
                            id: row
                            anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10 * win.s; anchors.rightMargin: 10 * win.s; spacing: 10 * win.s
                            IconImage {
                                Layout.preferredWidth: 32 * win.s; Layout.preferredHeight: 32 * win.s; Layout.alignment: Qt.AlignTop; asynchronous: true
                                source: modelData.image ? modelData.image : Quickshell.iconPath(modelData.appIcon || (modelData.appName || "").toLowerCase(), "dialog-information")
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 1
                                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.summary || modelData.appName || ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.DemiBold }
                                Text {
                                    Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                                    visible: text !== ""; text: (modelData.body || "").replace(/<[^>]*>/g, ""); color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * win.s
                                }
                            }
                            Glyph {
                                Layout.alignment: Qt.AlignTop; name: "close"; font.pixelSize: 14 * win.s; color: Theme.dim; opacity: nh.hovered ? 1 : 0
                                TapHandler { onTapped: modelData.dismiss() }
                            }
                        }
                        HoverHandler { id: nh; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: {
                                const a = modelData.actions.find(x => x.identifier === "default");
                                if (a) a.invoke(); else modelData.dismiss();
                                ShellState.notesOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
