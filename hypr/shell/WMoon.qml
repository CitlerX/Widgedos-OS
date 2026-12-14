import QtQuick
import QtQuick.Layouts
import Quickshell

// Tonight's moon
Card {
    id: w
    implicitWidth: 170 * s; implicitHeight: 170 * s
    hue: Theme.hue("system", 0.30); pad: 16
    SystemClock { id: clk; precision: SystemClock.Hours }
    readonly property real phase: ((((clk.date - Date.UTC(2000, 0, 6, 18, 14)) / 864e5) % 29.530588) + 29.530588) % 29.530588 / 29.530588
    readonly property string name: phase < 0.03 || phase > 0.97 ? "New moon" : phase < 0.22 ? "Waxing crescent" : phase < 0.28 ? "First quarter"
        : phase < 0.47 ? "Waxing gibbous" : phase < 0.53 ? "Full moon" : phase < 0.72 ? "Waning gibbous" : phase < 0.78 ? "Last quarter" : "Waning crescent"
    ColumnLayout {
        anchors.fill: parent; spacing: 6 * w.s
        Canvas {
            id: cv
            Layout.fillWidth: true; Layout.fillHeight: true
            onPaint: {
                const g = getContext("2d"), r = Math.min(width, height) / 2 - 2, cx = width / 2, cy = height / 2, p = w.phase;
                g.reset();
                g.fillStyle = "rgba(255,255,255,0.13)"; g.beginPath(); g.arc(cx, cy, r, 0, Math.PI * 2); g.fill();
                // the lit part: a half circle plus an ellipse that grows or eats into it
                const k = Math.cos(p * 2 * Math.PI), right = p < 0.5;
                g.fillStyle = "#f2f0e6"; g.beginPath();
                g.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, !right);
                g.ellipse(cx - Math.abs(k) * r, cy - r, Math.abs(k) * r * 2, r * 2);
                g.fill();
                if (k > 0) { g.fillStyle = "rgba(20,20,24,1)"; g.beginPath(); g.ellipse(cx - k * r, cy - r, k * r * 2, r * 2); g.globalCompositeOperation = "destination-out"; g.fill(); g.globalCompositeOperation = "source-over" }
            }
            Connections { target: w; function onPhaseChanged() { cv.requestPaint() } }
        }
        Text { Layout.alignment: Qt.AlignHCenter; text: w.name; color: Theme.text; font.family: w.ui; font.pixelSize: 13 * w.s; font.weight: Font.DemiBold }
    }
}
