import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

// Choose the wallpaper: the Widgdows glass picture or a Wallpaper Engine wallpaper from Steam
PanelWindow {
    id: win
    visible: ShellState.wallpaperOpen
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: Qt.rgba(0, 0, 0, 0.35)
    onVisibleChanged: if (visible) WallpaperEngine.refresh()

    readonly property var choices: [{ id: "widgdows", title: "Widgdows glass", preview: "file:///usr/share/widgdows/wallpapers/widgdows-glass-1920x1080.png" }]
        .concat(WallpaperEngine.items.map(i => ({ id: "we:" + i.id, title: i.title, preview: i.preview })))

    MouseArea { anchors.fill: parent; onClicked: ShellState.wallpaperOpen = false }
    Rectangle {
        anchors.centerIn: parent
        width: 980 * win.s; height: 660 * win.s; radius: 34 * win.s
        color: "transparent"
        GlassPanel { anchors.fill: parent; radius: parent.radius; bezel: 34 * win.s; fill: 0.42; tint: 0.04 }
        MouseArea { anchors.fill: parent }
        focus: true
        Keys.onEscapePressed: ShellState.wallpaperOpen = false
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 28 * win.s
            spacing: 14 * win.s
            Text { text: "Wallpaper"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 26 * win.s; font.weight: Font.DemiBold }
            Text {
                Layout.fillWidth: true; wrapMode: Text.WordWrap
                color: Theme.dim; font.family: Theme.ui; font.pixelSize: 15 * win.s
                text: !WallpaperEngine.available
                    ? "Wallpaper Engine for Linux is not installed. Install it with: sudo pacman -S linux-wallpaperengine-v3-bin"
                    : WallpaperEngine.items.length === 0
                        ? "No Wallpaper Engine wallpapers found. Install Wallpaper Engine in Steam (you need to own it), subscribe to wallpapers in the Workshop and let Steam download them."
                        : "Your Wallpaper Engine wallpapers from Steam. Scene and video wallpapers work best; some web wallpapers do not."
            }
            GridView {
                id: grid
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                cellWidth: width / 4; cellHeight: cellWidth * 0.72
                model: win.choices
                delegate: Item {
                    required property var modelData
                    width: grid.cellWidth; height: grid.cellHeight
                    readonly property bool chosen: Prefs.wallpaper === modelData.id
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 8 * win.s; radius: 20 * win.s
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: chosen ? 3 : 1; border.color: chosen ? Theme.on : Theme.line
                        clip: true
                        Image {
                            anchors.fill: parent; anchors.margins: 4 * win.s
                            source: modelData.preview; fillMode: Image.PreserveAspectCrop; asynchronous: true
                            sourceSize.width: 400
                        }
                        Rectangle {
                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                            height: 34 * win.s; color: Qt.rgba(0, 0, 0, 0.55); radius: parent.radius
                            Text { anchors.centerIn: parent; width: parent.width - 20; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                                   text: modelData.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s }
                        }
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Prefs.wallpaper = modelData.id }
                }
            }
            RowLayout {
                visible: WallpaperEngine.active
                spacing: 16 * win.s
                CheckBox {
                    checked: !Prefs.weMuted; onToggled: Prefs.weMuted = !checked
                    contentItem: Text { leftPadding: 30 * win.s; text: "Sound"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 16 * win.s; verticalAlignment: Text.AlignVCenter }
                }
                Text { text: "Frames per second"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 16 * win.s }
                Repeater {
                    model: [15, 30, 60]
                    RoundButton { required property int modelData; s: win.s * 0.7; icon: "monitor"; active: Prefs.weFps === modelData; onClicked: Prefs.weFps = modelData
                        Text { anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData; color: Theme.dim; font.pixelSize: 12 * win.s } }
                }
            }
        }
    }
}
