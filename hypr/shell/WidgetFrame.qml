import QtQuick
import QtQuick.Effects

// One widget on the desktop. In edit mode it wiggles, can be dragged (snapping into line) and has a remove button.
Item {
    id: f
    required property string wid
    required property string type
    required property real fx
    required property real fy
    required property string json
    readonly property var cfg: JSON.parse(json)
    property real s: 1
    property Item glass: null
    property real areaW: 1920
    property real areaH: 1080
    z: drag.active ? 10 : follows ? 9 : 0     // the widget being dragged (and its group) goes over the others
    width: view.item ? view.item.implicitWidth : 10
    height: view.item ? view.item.implicitHeight : 10

    function place() { if (!drag.active) { x = fx * areaW; y = fy * areaH } }
    onFxChanged: place()
    onFyChanged: place()
    onAreaWChanged: place()
    onAreaHChanged: place()
    Component.onCompleted: place()

    // appear: grow in softly
    scale: 0.85; opacity: 0
    NumberAnimation on scale { to: 1; duration: Theme.dur; easing.type: Theme.ease; running: true }
    NumberAnimation on opacity { to: 1; duration: 260; running: true }

    WidgetView {
        id: view
        type: f.type; s: f.s * (f.cfg.scale || 1); glass: f.glass; config: f.cfg
        layer.enabled: Widgets.editing
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1; shadowOpacity: 0.5; shadowVerticalOffset: 10 }
    }

    // edit mode: a gentle wiggle
    property real wob: 0
    rotation: Widgets.editing && !drag.active && Widgets.selected !== f.wid ? wob : 0
    SequentialAnimation on wob {
        running: Widgets.editing; loops: Animation.Infinite
        NumberAnimation { to: 0.7; duration: 140 + (f.wid.length % 5) * 12; easing.type: Easing.InOutSine }
        NumberAnimation { to: -0.7; duration: 140 + (f.wid.length % 3) * 15; easing.type: Easing.InOutSine }
    }
    Rectangle {   // remove
        visible: Widgets.editing
        x: -10 * f.s; y: -10 * f.s; width: 28 * f.s; height: width; radius: width / 2
        color: Qt.rgba(0.15, 0.15, 0.15, 0.9); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
        Glyph { anchors.centerIn: parent; name: "minus"; font.pixelSize: 18 * f.s }
        TapHandler { onTapped: Widgets.remove(f.wid) }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    // the other widgets of this widget's group follow it while it is dragged
    readonly property bool follows: Widgets.dragGroup !== "" && cfg.group === Widgets.dragGroup && !drag.active
    transform: Translate { x: f.follows ? Widgets.dragDx : 0; y: f.follows ? Widgets.dragDy : 0 }
    function others() { const l = []; for (const o of f.parent.children) if (o !== f && o.wid !== undefined && !(f.cfg.group && o.cfg.group === f.cfg.group)) l.push(o); return l }
    // auto-align: snap an edge or the middle to the screen, to the other widgets (or an even gap from them), else to the grid
    function snapTo(nx, ny) {
        const guides = [];
        if (Widgets.snap) {
            const T = 10 * f.s, G = Widgets.grid * f.s, gap = 16 * f.s, m = 24 * f.s;
            const best = (pos, size, lines, v) => {
                let hit = null;
                for (const at of lines) for (const off of [0, size / 2, size]) { const d = Math.abs(at - (pos + off)); if (d < T && (!hit || d < hit.d)) hit = { d: d, p: at - off, at: at } }
                if (hit) { guides.push({ v: v, at: hit.at }); return hit.p }
                return Math.round(pos / G) * G;
            };
            const vx = [m, f.areaW / 2, f.areaW - m], hy = [m, f.areaH / 2, f.areaH - m];
            for (const o of others()) {
                vx.push(o.x, o.x + o.width / 2, o.x + o.width, o.x - gap, o.x + o.width + gap);
                hy.push(o.y, o.y + o.height / 2, o.y + o.height, o.y - gap, o.y + o.height + gap);
            }
            nx = best(nx, f.width, vx, true); ny = best(ny, f.height, hy, false);
        }
        f.x = Math.max(0, Math.min(f.areaW - f.width, nx)); f.y = Math.max(0, Math.min(f.areaH - f.height, ny));
        Widgets.guides = guides; Widgets.dragDx = f.x - drag.x0; Widgets.dragDy = f.y - drag.y0;
    }
    DragHandler {
        id: drag
        enabled: Widgets.editing
        target: null
        cursorShape: Qt.ClosedHandCursor
        property real x0: 0
        property real y0: 0
        onActiveTranslationChanged: if (active) f.snapTo(x0 + activeTranslation.x, y0 + activeTranslation.y)
        onActiveChanged: {
            Widgets.dragging = active;
            if (active) { x0 = f.x; y0 = f.y; Widgets.dragDx = 0; Widgets.dragDy = 0; Widgets.dragGroup = f.cfg.group || ""; return }
            const pos = {}, dx = f.x - x0, dy = f.y - y0;
            pos[f.wid] = [f.x / f.areaW, f.y / f.areaH];
            if (f.cfg.group) for (const o of f.parent.children) if (o !== f && o.wid !== undefined && o.cfg.group === f.cfg.group) pos[o.wid] = [o.fx + dx / f.areaW, o.fy + dy / f.areaH];
            Widgets.moveMany(pos);
            Widgets.dragGroup = ""; Widgets.guides = [];
        }
    }
    TapHandler {
        gesturePolicy: TapHandler.DragThreshold
        onLongPressed: Widgets.editing = true
        onTapped: if (Widgets.editing) { if (point.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)) Widgets.pick(f.wid); else Widgets.selected = f.wid }
    }
    Rectangle {   // picked for grouping (Shift+click)
        visible: Widgets.editing && Widgets.picked.indexOf(f.wid) >= 0
        anchors.fill: parent; anchors.margins: -5 * f.s; radius: 38 * f.s; color: Qt.rgba(1, 1, 1, 0.08)
        border.width: 2.5 * f.s; border.color: "white"
    }
    Rectangle {   // selected for styling
        visible: Widgets.editing && Widgets.selected === f.wid
        anchors.fill: parent; anchors.margins: -5 * f.s; radius: 38 * f.s; color: "transparent"
        border.width: 2.5 * f.s; border.color: Theme.accent
    }
}
