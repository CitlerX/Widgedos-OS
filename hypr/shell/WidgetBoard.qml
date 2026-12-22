import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

// The Widgets panel, like Windows 11: slides in from the left (Widgets button on the PulseBar, or Super+W).
// Its widgets are its own list (Prefs.boardWidgets); "+" adds one, right-click a widget to remove it.
PanelWindow {
    id: win
    visible: ShellState.boardOpen || panel.x > -panel.width
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-board"
    WlrLayershell.keyboardFocus: ShellState.boardOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    property bool adding: false
    Connections { target: ShellState; function onBoardOpenChanged() { win.adding = false } }

    MouseArea { anchors.fill: parent; enabled: ShellState.boardOpen; onClicked: ShellState.boardOpen = false }

    Item {
        id: panel
        width: Math.min(460 * win.s, win.width - 40)
        anchors.top: parent.top; anchors.topMargin: (Prefs.showMenuBar ? 44 : 12) * win.s
        anchors.bottom: parent.bottom; anchors.bottomMargin: 96 * win.s
        x: ShellState.boardOpen ? 12 * win.s : -width - 20
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        GlassPanel { anchors.fill: parent; radius: 28 * win.s; bezel: 24 * win.s; fill: 0.7; tint: 0.04 }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        focus: ShellState.boardOpen
        Keys.onEscapePressed: ShellState.boardOpen = false

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 18 * win.s; spacing: 12 * win.s
            RowLayout {
                SystemClock { id: clk; precision: SystemClock.Minutes }
                Text { text: Qt.formatTime(clk.date, Prefs.clock24 ? "HH:mm" : "h:mm AP"); color: Theme.text; font.family: Theme.ui; font.pixelSize: 22 * win.s; font.weight: Font.Bold }
                Text { text: Qt.formatDate(clk.date, "dddd d MMMM"); color: Theme.dim; font.family: Theme.ui; font.pixelSize: 14 * win.s; Layout.leftMargin: 6 * win.s }
                Item { Layout.fillWidth: true }
                Rectangle {
                    implicitWidth: 34 * win.s; implicitHeight: 34 * win.s; radius: height / 2
                    color: Qt.rgba(1, 1, 1, ah.hovered || win.adding ? 0.18 : 0.08)
                    Glyph { anchors.centerIn: parent; name: win.adding ? "close" : "plus"; font.pixelSize: 18 * win.s }
                    HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: win.adding = !win.adding }
                }
            }

            // the widgets
            Flickable {
                visible: !win.adding
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                contentHeight: flow.implicitHeight
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                Flow {
                    id: flow; width: parent.width; spacing: 10 * win.s
                    Repeater {
                        model: Prefs.boardWidgets
                        Item {
                            id: cell
                            required property string modelData
                            required property int index
                            readonly property string type: modelData.split("#")[0]
                            readonly property string wid: "board-" + modelData
                            // as big as on the desktop, smaller when it would not fit the panel
                            readonly property real fit: Math.min(win.s, flow.width / Math.max(1, Widgets.kind(type).w))
                            width: v.item ? v.item.implicitWidth : 10; height: v.item ? v.item.implicitHeight : 10
                            WidgetView { id: v; type: cell.type; s: cell.fit; config: Object.assign({}, Widgets.board[cell.wid], { id: cell.wid, type: cell.type }) }
                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: Widgets.boardRemove(cell.index)
                            }
                        }
                    }
                }
                Text {
                    visible: Prefs.boardWidgets.length === 0; width: parent.width; wrapMode: Text.WordWrap
                    text: "No widgets yet. Press + to add some."; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 14 * win.s
                }
            }

            // adding: every kind of widget
            ListView {
                id: kinds
                visible: win.adding
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 2 * win.s
                model: Widgets.kinds.filter((k, i) => Widgets.kinds.findIndex(x => x.type === k.type) === i)
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: Rectangle {
                    required property var modelData
                    width: kinds.width; height: 38 * win.s; radius: 9 * win.s
                    color: kh.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Text { x: 12 * win.s; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s }
                    Glyph { anchors.right: parent.right; anchors.rightMargin: 12 * win.s; anchors.verticalCenter: parent.verticalCenter; name: "plus"; font.pixelSize: 16 * win.s; color: Theme.dim }
                    HoverHandler { id: kh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { Widgets.boardAdd(modelData.type); win.adding = false } }
                }
            }
            Text {
                visible: !win.adding && Prefs.boardWidgets.length > 0
                text: "Right-click a widget to remove it"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11 * win.s
            }
        }
    }
}
