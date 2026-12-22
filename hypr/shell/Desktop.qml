import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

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
    // edit mode takes the keyboard, so Esc works without clicking the desktop first
    WlrLayershell.keyboardFocus: Widgets.editing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    Shortcut {
        sequence: "Escape"; enabled: Widgets.editing; context: Qt.WindowShortcut
        onActivated: win.back()
    }
    // Esc or a click on the empty desktop: first drop the picked widgets, then the one being styled, then leave edit mode
    function back() { if (Widgets.picked.length) Widgets.picked = []; else if (Widgets.selected) Widgets.selected = ""; else Widgets.editing = false }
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
            else { menu.visible = false; if (Widgets.editing) win.back() }
        }
    }

    // auto-align: the grid, while dragging
    Canvas {
        id: gridDots
        anchors.fill: parent
        visible: Widgets.dragging && Widgets.snap
        opacity: 0.35
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const c = getContext("2d"), g = Widgets.grid * win.s;
            c.clearRect(0, 0, width, height); c.fillStyle = "white";
            for (let x = g; x < width; x += g) for (let y = g; y < height; y += g) c.fillRect(x - 1, y - 1, 2, 2);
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
        rev++;
    }
    property int rev: 0
    Connections { target: Widgets; function onItemsChanged() { win.sync() } }
    Component.onCompleted: sync()
    // the widgets step back (40 %, no colour) while an app is in front and come back on the bare desktop
    readonly property var hws: { const m = Hyprland.monitorFor(modelData); return m ? m.activeWorkspace : null }
    readonly property bool busy: !Widgets.editing && !!hws && hws.toplevels.values.some(t => !Hypr.isMinimized(t))
    Item {
        anchors.fill: parent
        visible: Prefs.showWidgets || Widgets.editing
        opacity: win.busy ? 0.4 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        layer.enabled: win.busy
        layer.effect: MultiEffect { saturation: -1 }
        // edit mode: a frame around each group of widgets
        Repeater {
            model: Widgets.editing ? win.groupBoxes() : []
            Rectangle {
                required property var modelData
                x: modelData.x - 12 * win.s; y: modelData.y - 12 * win.s; width: modelData.w + 24 * win.s; height: modelData.h + 24 * win.s
                radius: 44 * win.s; color: Theme.fg(0.05); border.width: 1.5; border.color: Theme.fg(0.35)
            }
        }
        Repeater {
            id: frames
            model: lm
            delegate: WidgetFrame { s: win.s; glass: win.glass; areaW: win.width; areaH: win.height }
        }
    }
    // the rectangle around each group (worked out again when widgets move)
    function groupBoxes() {
        win.rev; win.width; win.height; Widgets.dragDx; Widgets.dragDy;
        const b = {};
        for (let i = 0; i < frames.count; i++) {
            const o = frames.itemAt(i); if (!o || !o.cfg.group) continue;
            const t = o.follows ? [Widgets.dragDx, Widgets.dragDy] : [0, 0], g = o.cfg.group;
            const x0 = o.x + t[0], y0 = o.y + t[1], r = b[g] || (b[g] = { x: x0, y: y0, r: x0 + o.width, bt: y0 + o.height });
            r.x = Math.min(r.x, x0); r.y = Math.min(r.y, y0); r.r = Math.max(r.r, x0 + o.width); r.bt = Math.max(r.bt, y0 + o.height);
        }
        return Object.keys(b).map(k => ({ x: b[k].x, y: b[k].y, w: b[k].r - b[k].x, h: b[k].bt - b[k].y }));
    }
    // auto-align: the lines a widget snapped to
    Repeater {
        model: Widgets.dragging ? Widgets.guides : []
        Rectangle {
            required property var modelData
            x: modelData.v ? modelData.at - 0.75 : 0; y: modelData.v ? 0 : modelData.at - 0.75
            width: modelData.v ? 1.5 : win.width; height: modelData.v ? win.height : 1.5
            color: Theme.accent; opacity: 0.9
        }
    }
    // the frames of some widgets, by id
    function framesOf(ids) { const l = []; for (let i = 0; i < frames.count; i++) { const o = frames.itemAt(i); if (o && ids.indexOf(o.wid) >= 0) l.push(o) } return l }
    // save new places; a grouped widget that moved takes the rest of its group along by the same amount
    function save(pos) {
        for (const o of framesOf(Object.keys(pos))) {
            if (!o.cfg.group) continue;
            const dx = pos[o.wid][0] - o.fx, dy = pos[o.wid][1] - o.fy;
            for (const p of framesOf(Widgets.items.filter(i => i.group === o.cfg.group).map(i => i.id))) if (!pos[p.wid]) pos[p.wid] = [p.fx + dx, p.fy + dy];
        }
        Widgets.moveMany(pos);
    }
    // line the picked widgets up: "left", "top", "middle" (same centre line), or "even" (the same gap between each)
    function align(how) {
        const l = framesOf(Widgets.picked), pos = {}; if (l.length < 2) return;
        const W = win.width, H = win.height;
        if (how === "left") { const x = Math.min(...l.map(o => o.x)); for (const o of l) pos[o.wid] = [x / W, o.y / H] }
        else if (how === "top") { const y = Math.min(...l.map(o => o.y)); for (const o of l) pos[o.wid] = [o.x / W, y / H] }
        else if (how === "middle") { const c = l.reduce((a, o) => a + o.y + o.height / 2, 0) / l.length; for (const o of l) pos[o.wid] = [o.x / W, (c - o.height / 2) / H] }
        else {   // spread along the direction they are already spread in, keeping the first and the last where they are
            const sx = Math.max(...l.map(o => o.x)) - Math.min(...l.map(o => o.x)), sy = Math.max(...l.map(o => o.y)) - Math.min(...l.map(o => o.y)), hz = sx >= sy;
            l.sort((a, b) => hz ? a.x - b.x : a.y - b.y);
            const a = l[0], z = l[l.length - 1], used = l.reduce((t, o) => t + (hz ? o.width : o.height), 0);
            const gap = ((hz ? z.x + z.width - a.x : z.y + z.height - a.y) - used) / (l.length - 1);
            let at = hz ? a.x : a.y;
            for (const o of l) { pos[o.wid] = hz ? [at / W, o.y / H] : [o.x / W, at / H]; at += (hz ? o.width : o.height) + gap }
        }
        save(pos);
    }
    // arrow keys: move the picked widgets (or the one being styled) one grid step; with Shift five
    function nudge(dx, dy) {
        const ids = Widgets.picked.length ? Widgets.picked : Widgets.selected ? [Widgets.selected] : [];
        const g = Widgets.grid * win.s, pos = {};
        for (const o of framesOf(ids)) pos[o.wid] = [(o.x + dx * g) / win.width, (o.y + dy * g) / win.height];
        if (Object.keys(pos).length) save(pos);
    }
    Shortcut { sequence: "Left"; enabled: Widgets.editing; onActivated: win.nudge(-1, 0) }
    Shortcut { sequence: "Right"; enabled: Widgets.editing; onActivated: win.nudge(1, 0) }
    Shortcut { sequence: "Up"; enabled: Widgets.editing; onActivated: win.nudge(0, -1) }
    Shortcut { sequence: "Down"; enabled: Widgets.editing; onActivated: win.nudge(0, 1) }
    Shortcut { sequence: "Shift+Left"; enabled: Widgets.editing; onActivated: win.nudge(-5, 0) }
    Shortcut { sequence: "Shift+Right"; enabled: Widgets.editing; onActivated: win.nudge(5, 0) }
    Shortcut { sequence: "Shift+Up"; enabled: Widgets.editing; onActivated: win.nudge(0, -5) }
    Shortcut { sequence: "Shift+Down"; enabled: Widgets.editing; onActivated: win.nudge(0, 5) }
    // a new widget goes in the first free place on the grid (top to bottom, left to right), not on top of another one
    function freeSpot(w, h) {
        const g = Widgets.grid * win.s, gap = 16 * win.s, top = (Prefs.showMenuBar ? 60 : 24) * win.s, rs = [];
        for (let i = 0; i < frames.count; i++) { const o = frames.itemAt(i); if (o) rs.push([o.x - gap, o.y - gap, o.x + o.width + gap, o.y + o.height + gap]) }
        for (let y = Math.ceil(top / g) * g; y + h < win.height * 0.6; y += g)
            for (let x = Math.ceil(24 * win.s / g) * g; x + w < win.width - 24 * win.s; x += g)
                if (!rs.some(r => x < r[2] && x + w > r[0] && y < r[3] && y + h > r[1])) return [x / win.width, y / win.height];
        return [0.42, 0.30];
    }
    // "Tidy up": every widget onto the grid
    function tidy() {
        const G = Widgets.grid * win.s, pos = {};
        for (let i = 0; i < frames.count; i++) {
            const o = frames.itemAt(i); if (!o) continue;
            pos[o.wid] = [Math.round(o.x / G) * G / win.width, Math.round(o.y / G) * G / win.height];
        }
        Widgets.moveMany(pos);
    }

    // edit mode: "Done" at the top, the gallery at the bottom
    Rectangle {
        visible: Widgets.editing
        // just above the gallery, so the island and menu bar at the top never cover it
        anchors.bottom: gallery.top; anchors.bottomMargin: 16 * win.s; anchors.horizontalCenter: parent.horizontalCenter
        width: doneRow.implicitWidth + 40 * win.s; height: 48 * win.s; radius: height / 2; color: "transparent"
        GlassPanel { anchors.fill: parent; radius: parent.radius; bezel: 20 * win.s; fill: 0.5; tint: 0.08 }
        Row {
            id: doneRow; anchors.centerIn: parent; spacing: 12 * win.s
            readonly property string selGroup: Widgets.groupOf(Widgets.selected)
            Text { anchors.verticalCenter: parent.verticalCenter; text: Widgets.picked.length ? Widgets.picked.length + " picked" : "Drag to move · click to style · Shift+click to pick several · arrows nudge · Esc to finish"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 15 * win.s }
            component Pill: Rectangle {
                property string label
                property bool on: false
                signal hit()
                anchors.verticalCenter: parent.verticalCenter
                width: pl.implicitWidth + 28 * win.s; height: 34 * win.s; radius: height / 2
                color: on ? Theme.accent : Theme.fg(ph.hovered ? 0.22 : 0.12)
                Text { id: pl; anchors.centerIn: parent; text: parent.label; color: "white"; font.family: Theme.ui; font.pixelSize: 14 * win.s; font.weight: Font.DemiBold }
                HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: parent.hit() }
            }
            Pill { visible: Widgets.picked.length < 2; label: "Snap"; on: Widgets.snap; onHit: Widgets.setSnap(!Widgets.snap) }
            Pill { visible: Widgets.picked.length < 2; label: "Tidy up"; onHit: win.tidy() }
            Pill { visible: Widgets.picked.length >= 2; label: "Align left"; onHit: win.align("left") }
            Pill { visible: Widgets.picked.length >= 2; label: "Align top"; onHit: win.align("top") }
            Pill { visible: Widgets.picked.length >= 2; label: "Centre row"; onHit: win.align("middle") }
            Pill { visible: Widgets.picked.length >= 3; label: "Space evenly"; onHit: win.align("even") }
            Pill { visible: Widgets.picked.length >= 2; label: "Group"; onHit: Widgets.group(Widgets.picked) }
            Pill { visible: !Widgets.picked.length && doneRow.selGroup !== ""; label: "Ungroup"; onHit: Widgets.ungroup(doneRow.selGroup) }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 88 * win.s; height: 34 * win.s; radius: height / 2; color: Theme.accent
                Text { anchors.centerIn: parent; text: "Done"; color: "white"; font.family: Theme.ui; font.pixelSize: 15 * win.s; font.weight: Font.DemiBold }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.editing = false }
            }
        }
    }
    WidgetInspector {
        z: 1   // over the gallery on small screens
        visible: Widgets.editing && !!it
        // on the other side of the screen from the widget being styled
        x: it && it.x > 0.45 ? 30 * win.s : parent.width - width - 30 * win.s
        anchors.top: parent.top; anchors.topMargin: 140 * win.s
    }
    WidgetGallery {
        id: gallery
        place: (w, h) => win.freeSpot(w, h)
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
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { menu.visible = false; modelData[2]() } }
                }
            }
        }
    }
}
