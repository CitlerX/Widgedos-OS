import QtQuick

// Code your own widget: a JavaScript function draws it on a canvas, many times a second.
//   function render(ctx, frame) { ... }   frame: { width, height, time (s), count, theme: { color, background } }
// Write it yourself, or ask an AI assistant for one and paste it in (Edit widgets > style > Code).
Card {
    id: w
    implicitWidth: 300 * s; implicitHeight: 200 * s
    hue: Theme.hue("system", 0.30); pad: 0
    // empty: the sample from the gallery (Widgets.qml), so a new widget shows something at once
    readonly property string code: item && item.code ? item.code : Widgets.kind("code").fields[0][2]
    property var fn: null
    property string err: ""
    property int count: 0
    readonly property double started: Date.now()
    function compile() {
        try { fn = new Function("ctx", "frame", code + "\n;if (typeof render === 'function') render(ctx, frame);"); err = "" }
        catch (e) { fn = null; err = String(e) }
        cv.requestPaint();
    }
    onCodeChanged: compile()
    Component.onCompleted: compile()
    Timer {
        interval: 1000 / Math.max(1, Math.min(60, parseInt(w.item && w.item.fps ? w.item.fps : "30") || 30))
        running: w.visible && !!w.fn && !w.err; repeat: true
        onTriggered: { w.count++; cv.requestPaint() }
    }
    Canvas {
        id: cv
        anchors.fill: parent
        onPaint: {
            const g = getContext("2d");
            g.reset();
            if (!w.fn) return;
            try { w.fn(g, { width: width, height: height, time: (Date.now() - w.started) / 1000, count: w.count, theme: { color: String(w.fg), background: "transparent" } }) }
            catch (e) { w.err = String(e) }
        }
    }
    Text {
        visible: w.err !== ""; anchors.fill: parent; anchors.margins: 12 * w.s
        text: w.err; wrapMode: Text.Wrap; color: "#ff6961"; font.family: "monospace"; font.pixelSize: 11 * w.s
    }
}
