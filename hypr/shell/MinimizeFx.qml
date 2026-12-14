import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Window animation for minimize and restore: a live picture of the window shrinks and flows into its
// place in the PulseBar (and grows back out of it). Draws on top of everything and takes no clicks.
PanelWindow {
    id: fx
    required property ShellScreen modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-fx"
    color: "transparent"
    mask: Region {}
    visible: busy
    property bool busy: false
    property var target: null
    property bool down: true
    property rect fromR
    property rect toR

    Component.onCompleted: { const m = Hypr.fx; m[modelData.name] = fx; Hypr.fx = m }

    function winRect(t) {
        const o = t.lastIpcObject || {};
        const m = t.monitor;
        if (!o.at || !o.size) return Qt.rect(width * 0.2, height * 0.15, width * 0.6, height * 0.6);
        return Qt.rect(o.at[0] - (m ? m.x : 0), o.at[1] - (m ? m.y : 0), o.size[0], o.size[1]);
    }
    function slotRect() {
        const b = ShellState.bars[modelData.name];
        return b ? b.slot() : Qt.rect(width / 2 + 160, height - 64, 72, 44);
    }
    function minimize(t) {
        if (busy) return false;
        target = t; down = true; fromR = winRect(t); toR = slotRect();
        shot.x = fromR.x; shot.y = fromR.y; shot.width = fromR.width; shot.height = fromR.height; shot.opacity = 1;
        busy = true; waitShot.restart();
        return true;
    }
    function restore(t) {
        if (busy) return false;
        target = t; down = false; fromR = slotRect(); toR = winRect(t);
        shot.x = fromR.x; shot.y = fromR.y; shot.width = fromR.width; shot.height = fromR.height; shot.opacity = 0.4;
        busy = true; waitShot.restart();
        return true;
    }
    // wait (briefly) for the first frame of the window picture, then hide the real window and animate
    Timer { id: waitShot; interval: 16; repeat: true; property int n: 0
        onTriggered: {
            if (!shot.hasContent && ++n < 8) return;
            stop(); n = 0;
            if (fx.down) Hypr.hide(fx.target);
            flow.start();
        }
    }
    ParallelAnimation {
        id: flow
        NumberAnimation { target: shot; property: "x"; to: fx.toR.x; duration: 420; easing.type: Easing.InOutCubic }
        NumberAnimation { target: shot; property: "y"; to: fx.toR.y; duration: 420; easing.type: fx.down ? Easing.InQuart : Easing.OutQuart }
        NumberAnimation { target: shot; property: "width"; to: fx.toR.width; duration: 420; easing.type: Easing.InOutCubic }
        NumberAnimation { target: shot; property: "height"; to: fx.toR.height; duration: 420; easing.type: Easing.InOutCubic }
        NumberAnimation { target: shot; property: "opacity"; to: fx.down ? 0.35 : 1; duration: 420 }
        onFinished: {
            if (!fx.down) Hypr.show(fx.target);
            done.restart();
        }
    }
    Timer { id: done; interval: fx.down ? 10 : 90; onTriggered: { fx.busy = false; fx.target = null } }

    ScreencopyView {
        id: shot
        captureSource: fx.target ? fx.target.wayland : null
        live: fx.busy
        // a slight genie bend: narrower at the bottom while it flows down
        transform: Scale { origin.x: shot.width / 2; origin.y: shot.height; xScale: 1 - 0.12 * flow.running }
    }
}
