import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// The desktop layer on each screen: the clock on the left, the cards on the right (under all windows)
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "widgdows-desktop"
    color: "transparent"

    ClockWidget {
        s: win.s
        anchors.left: parent.left; anchors.leftMargin: 110 * win.s
        anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -50 * win.s
    }
    ColumnLayout {
        width: 400 * win.s
        anchors.right: parent.right; anchors.rightMargin: 90 * win.s
        anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -40 * win.s
        spacing: 16 * win.s
        DeviceCard { s: win.s; Layout.fillWidth: true }
        TogglesCard { s: win.s; Layout.fillWidth: true }
        MediaCard { s: win.s; Layout.fillWidth: true }
    }
}
