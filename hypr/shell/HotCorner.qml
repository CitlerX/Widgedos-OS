import QtQuick
import Quickshell
import Quickshell.Wayland

// Hot corner: push the pointer into the top-left corner of a screen to open (or close) Overview
PanelWindow {
    required property ShellScreen modelData
    screen: modelData
    visible: Prefs.hotCorner
    anchors { top: true; left: true }
    implicitWidth: 3; implicitHeight: 3
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-hotcorner"
    color: "transparent"
    HoverHandler { id: h; onHoveredChanged: if (hovered) wait.restart(); else wait.stop() }
    Timer { id: wait; interval: 150; onTriggered: ShellState.toggleOverview() }
}
