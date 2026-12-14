import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// The desktop on each screen: the wallpaper and the Orchard widgets (under all windows).
// "Edit widgets" lifts it above the windows: widgets wiggle, can be moved and removed, and the gallery adds new ones.
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: Widgets.editing ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "widgdows-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: WallpaperEngine.active ? "transparent" : "black"
    readonly property Item glass: WallpaperEngine.active ? null : frost

    // wallpaper, and a frosted copy the glass widgets look through
    Image {
        id: pic
        anchors.fill: parent
        visible: !WallpaperEngine.active
        source: Walls.path
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(win.width, win.height)
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }
    MultiEffect {
        id: blurred
        anchors.fill: parent
        source: pic
        blurEnabled: true; blur: 1.0; blurMax: 64
        saturation: 0.25; brightness: -0.03
    }
    ShaderEffectSource { id: frost; anchors.fill: parent; sourceItem: blurred; hideSource: true; visible: false }

    // the desktop itself: right click for the menu, click to close things
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton) { menu.x = Math.min(m.x, win.width - menu.width - 8); menu.y = Math.min(m.y, win.height - menu.height - 8); menu.visible = true }
            else { menu.visible = false; if (Widgets.editing) Widgets.editing = false }
        }
    }

    // widgets
    ListModel { id: lm }
    function sync() {
        const items = Widgets.items || [];
        for (let i = lm.count - 1; i >= 0; i--) if (!items.some(x => x.id === lm.get(i).wid)) lm.remove(i);
        for (const it of items) {
            let at = -1;
            for (let i = 0; i < lm.count; i++) if (lm.get(i).wid === it.id) { at = i; break }
            const js = JSON.stringify(it);
            if (at < 0) lm.append({ wid: it.id, type: it.type, fx: it.x, fy: it.y, json: js });
            else { lm.setProperty(at, "fx", it.x); lm.setProperty(at, "fy", it.y); if (lm.get(at).json !== js) lm.setProperty(at, "json", js) }
        }
    }
    Connections { target: Widgets; function onItemsChanged() { win.sync() } }
    Component.onCompleted: sync()
    Item {
        anchors.fill: parent
        visible: Prefs.showWidgets || Widgets.editing
        Repeater {
            model: lm
            delegate: WidgetFrame { s: win.s; glass: win.glass; areaW: win.width; areaH: win.height }
        }
    }

    // edit mode: "Done" at the top, the gallery at the bottom
    Rectangle {
        visible: Widgets.editing
        anchors.top: parent.top; anchors.topMargin: 70 * win.s; anchors.horizontalCenter: parent.horizontalCenter
        width: doneRow.implicitWidth + 40 * win.s; height: 48 * win.s; radius: height / 2; color: "transparent"
        GlassPanel { anchors.fill: parent; radius: parent.radius; bezel: 20 * win.s; fill: 0.5; tint: 0.08 }
        Row {
            id: doneRow; anchors.centerIn: parent; spacing: 18 * win.s
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Drag to move · click to style"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 15 * win.s }
            Rectangle {
                width: 88 * win.s; height: 34 * win.s; radius: height / 2; color: Theme.accent
                Text { anchors.centerIn: parent; text: "Done"; color: "white"; font.family: Theme.ui; font.pixelSize: 15 * win.s; font.weight: Font.DemiBold }
                TapHandler { onTapped: Widgets.editing = false }
            }
        }
    }
    WidgetInspector {
        visible: Widgets.editing && !!it
        // on the other side of the screen from the widget being styled
        x: it && it.x > 0.45 ? 30 * win.s : parent.width - width - 30 * win.s
        anchors.top: parent.top; anchors.topMargin: 140 * win.s
    }
    WidgetGallery {
        visible: Widgets.editing
        s: win.s; glass: win.glass
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 120 * win.s
        width: Math.min(parent.width - 80 * win.s, 1500 * win.s)
    }

    // right-click menu
    Rectangle {
        id: menu
        visible: false
        width: 240 * win.s; height: mcol.implicitHeight + 12 * win.s; radius: 14 * win.s; color: "transparent"
        GlassPanel { anchors.fill: parent; radius: parent.radius; bezel: 14 * win.s; fill: 0.62; tint: 0.06 }
        Column {
            id: mcol; anchors.centerIn: parent; width: parent.width - 12 * win.s
            Repeater {
                model: [["widgets", "Edit widgets", () => Widgets.editing = true],
                        ["image", "Change wallpaper…", () => ShellState.openSettings("wallpaper")],
                        ["cog", "System Settings…", () => ShellState.openSettings("general")],
                        ["terminal", "Open terminal", () => ShellState.run("kitty")]]
                Rectangle {
                    required property var modelData
                    width: mcol.width; height: 36 * win.s; radius: 8 * win.s
                    color: mh.hovered ? Theme.accent : "transparent"
                    Row {
                        anchors.verticalCenter: parent.verticalCenter; x: 10 * win.s; spacing: 10 * win.s
                        Glyph { name: modelData[0]; font.pixelSize: 17 * win.s }
                        Text { text: modelData[1]; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s }
                    }
                    HoverHandler { id: mh }
                    TapHandler { onTapped: { menu.visible = false; modelData[2]() } }
                }
            }
        }
    }
}
