import QtQuick
import QtQuick.Effects

// One widget on the desktop. In edit mode it wiggles, can be dragged and has a remove button.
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
    NumberAnimation on scale { to: 1; duration: 420; easing.type: Easing.OutBack; running: true }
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
    DragHandler {
        id: drag
        enabled: Widgets.editing
        target: f
        cursorShape: Qt.ClosedHandCursor
        onActiveChanged: {
            Widgets.dragging = active;
            if (!active) Widgets.move(f.wid, f.x / f.areaW, f.y / f.areaH); else Widgets.selected = f.wid;
        }
    }
    TapHandler { onLongPressed: Widgets.editing = true; onTapped: if (Widgets.editing) Widgets.selected = f.wid; gesturePolicy: TapHandler.DragThreshold }
    Rectangle {   // selected for styling
        visible: Widgets.editing && Widgets.selected === f.wid
        anchors.fill: parent; anchors.margins: -5 * f.s; radius: 38 * f.s; color: "transparent"
        border.width: 2.5 * f.s; border.color: Theme.accent
    }
}
