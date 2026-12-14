import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// The desktop on each screen: wallpaper, the dot-matrix clock and the liquid glass cards (under all windows)
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    readonly property string wp: "/usr/share/widgdows/wallpapers/"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "widgdows-desktop"
    color: WallpaperEngine.active ? "transparent" : "black"
    readonly property Item glass: WallpaperEngine.active ? null : frost

    Image { visible: !WallpaperEngine.active; anchors.fill: parent; source: win.wp + "widgdows-glass-3840x2160.png"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    // the frosted copy the glass cards look through
    Image { id: frostImg; anchors.fill: parent; source: win.wp + "widgdows-glass-frost.png"; fillMode: Image.PreserveAspectCrop; visible: false }
    ShaderEffectSource { id: frost; anchors.fill: parent; sourceItem: frostImg; hideSource: true; visible: false }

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
        DeviceCard { s: win.s; glass: win.glass; Layout.fillWidth: true }
        TogglesCard { s: win.s; glass: win.glass; Layout.fillWidth: true }
        MediaCard { s: win.s; glass: win.glass; Layout.fillWidth: true }
    }
}
