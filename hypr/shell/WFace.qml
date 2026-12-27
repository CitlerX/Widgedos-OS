import QtQuick

// A face made of dots, like a little dot-matrix display: two eyes that blink and look around, and a small mouth
Card {
    id: w
    implicitWidth: 260 * s; implicitHeight: 260 * s
    hue: Theme.hue("system", 0.30); pad: 16
    property real look: 0          // -1 left .. 1 right
    property real lookY: 0
    property real lid: 1           // 1 open, 0 shut
    Timer {   // now and then: glance somewhere, sometimes blink
        interval: 1800 + Math.random() * 2200; running: w.visible; repeat: true
        onTriggered: {
            interval = 1800 + Math.random() * 2200;
            if (Math.random() < 0.6) { w.look = Math.round(Math.random() * 2 - 1); w.lookY = Math.random() < 0.3 ? (Math.random() < 0.5 ? -1 : 1) : 0 }
            if (Math.random() < 0.7) blink.restart();
        }
    }
    SequentialAnimation {
        id: blink
        NumberAnimation { target: w; property: "lid"; to: 0; duration: 70 }
        PauseAnimation { duration: 50 }
        NumberAnimation { target: w; property: "lid"; to: 1; duration: 110 }
    }
    Behavior on look { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on lookY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    onLookChanged: cv.requestPaint()
    onLookYChanged: cv.requestPaint()
    onLidChanged: cv.requestPaint()
    onFgChanged: cv.requestPaint()

    Canvas {
        id: cv
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d"), n = 22, d = Math.min(width, height) / n, ox = (width - d * n) / 2, oy = (height - d * n) / 2;
            g.reset();
            const lit = (cx, cy) => { g.beginPath(); g.arc(ox + (cx + 0.5) * d, oy + (cy + 0.5) * d, d * 0.36, 0, Math.PI * 2); g.fill() };
            // the dim grid behind, like an unlit display
            g.fillStyle = Qt.rgba(1, 1, 1, 0.06);
            for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) lit(x, y);
            // eyes: 5 wide, 7 tall (fewer rows while blinking), shifted where they look
            g.fillStyle = w.fg;
            const rows = Math.max(1, Math.round(7 * w.lid)), dx = Math.round(w.look * 2), dy = Math.round(w.lookY * 1.5);
            for (const ex of [4, 13]) for (let y = 0; y < rows; y++) for (let x = 0; x < 5; x++) {
                if ((y === 0 || y === rows - 1) && (x === 0 || x === 4) && rows > 2) continue;   // rounded corners
                lit(ex + x + dx, 5 + Math.floor((7 - rows) / 2) + y + dy);
            }
            // cheeks and mouth
            g.fillStyle = "#ff453a"; lit(3, 14); lit(18, 14);
            g.fillStyle = w.fg; lit(10, 16); lit(11, 16); lit(10, 17); lit(11, 17);
        }
    }
}
