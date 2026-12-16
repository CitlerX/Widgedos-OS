import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// The Widgdows app's finishes for a widget card: liquid (the glass itself), gloss, frost, soft (neu), metal, holo,
// grain, neon, CRT, aurora, shimmer, grid, stripes, carbon, outline. Some replace the glass, some lie on top of it.
Item {
    id: f
    property string fin: ""
    property real radius: 34
    property color accent: Theme.accent
    property color tone: "#2a2d34"           // the widget's colour, for "soft"
    readonly property bool replaces: ["neu", "metal", "neon", "crt", "aurora", "grid", "carbon", "outline"].indexOf(fin) >= 0
    readonly property color fg: fin === "metal" ? "#1c1f24" : fin === "crt" ? "#7dff9a" : fin === "grid" ? "#d6e8ff" : Theme.text
    readonly property var names: ["", "liquid", "gloss", "frost", "neu", "metal", "holo", "grain", "neon", "crt", "aurora", "shimmer", "grid", "stripes", "carbon", "outline"]
    visible: fin !== "" && fin !== "liquid"

    // neon glows outside the card
    RectangularShadow {
        visible: f.fin === "neon"; anchors.fill: parent; radius: f.radius; blur: 26; spread: 2; color: f.accent
    }
    ClippingRectangle {
        anchors.fill: parent; radius: f.radius; color: "transparent"
        // backgrounds that replace the glass
        Rectangle {
            anchors.fill: parent; visible: f.replaces && f.fin !== "aurora"
            color: ({ neu: f.tone, neon: "#07030f", crt: "#081a0c", grid: "#0d2a52", carbon: "#16171a", outline: Qt.rgba(0, 0, 0, 0.12) })[f.fin] || "transparent"
            gradient: f.fin === "metal" ? metalG : null
            Gradient { id: metalG; GradientStop { position: 0; color: "#e9ecef" } GradientStop { position: 0.48; color: "#b8bec6" } GradientStop { position: 0.52; color: "#9aa1aa" } GradientStop { position: 1; color: "#d4d8dd" } }
        }
        Rectangle {   // aurora: a slow, moving colour gradient
            visible: f.fin === "aurora"; width: parent.width * 3; height: parent.height
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#00ffa3" } GradientStop { position: 0.25; color: "#7b5cff" } GradientStop { position: 0.5; color: "#00c8ff" }
                GradientStop { position: 0.75; color: "#ff6ad5" } GradientStop { position: 1; color: "#00ffa3" } }
            SequentialAnimation on x { running: f.fin === "aurora"; loops: Animation.Infinite
                NumberAnimation { from: 0; to: -f.width * 2; duration: 12000; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 12000; easing.type: Easing.InOutSine } }
        }
        Rectangle {   // gloss: a glassy highlight on the top half
            anchors.fill: parent; visible: f.fin === "gloss"
            gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.5) } GradientStop { position: 0.42; color: Qt.rgba(1, 1, 1, 0.16) }
                GradientStop { position: 0.44; color: Qt.rgba(1, 1, 1, 0) } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.22) } }
        }
        Rectangle {   // frost: whiter, milkier glass
            anchors.fill: parent; visible: f.fin === "frost"
            gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.42) } GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.20) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.16) } }
        }
        Rectangle {   // holo and shimmer: a moving rainbow or a moving glint
            visible: f.fin === "holo" || f.fin === "shimmer"; width: parent.width * 3; height: parent.height
            opacity: f.fin === "holo" ? 0.42 : 1
            gradient: f.fin === "holo" ? holoG : shimG
            Gradient { id: holoG; orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ff6ec7" } GradientStop { position: 0.2; color: "#7873f5" } GradientStop { position: 0.4; color: "#4adede" }
                GradientStop { position: 0.6; color: "#a8ff78" } GradientStop { position: 0.8; color: "#ffd166" } GradientStop { position: 1; color: "#ff6ec7" } }
            Gradient { id: shimG; orientation: Gradient.Horizontal
                GradientStop { position: 0.40; color: "transparent" } GradientStop { position: 0.47; color: Qt.rgba(1, 1, 1, 0.55) }
                GradientStop { position: 0.53; color: Qt.rgba(1, 1, 1, 0.08) } GradientStop { position: 0.60; color: "transparent" } }
            SequentialAnimation on x { running: f.fin === "holo" || f.fin === "shimmer"; loops: Animation.Infinite
                NumberAnimation { from: 0; to: -f.width * 2; duration: f.fin === "holo" ? 6000 : 3500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: f.fin === "holo" ? 6000 : 0 } }
        }
        Canvas {   // patterns: grain, CRT lines, grid, stripes, carbon weave, brushed metal
            id: pat
            anchors.fill: parent
            visible: ["grain", "crt", "grid", "stripes", "carbon", "metal"].indexOf(f.fin) >= 0
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onVisibleChanged: requestPaint()
            Connections { target: f; function onFinChanged() { pat.requestPaint() } }
            onPaint: {
                const g = getContext("2d"); g.reset(); const W = width, H = height;
                if (f.fin === "grain") { for (let i = 0; i < W * H / 9; i++) { g.fillStyle = Math.random() < 0.5 ? "rgba(255,255,255,0.10)" : "rgba(0,0,0,0.14)"; g.fillRect(Math.random() * W, Math.random() * H, 1.2, 1.2) } }
                else if (f.fin === "crt") { g.fillStyle = "rgba(0,0,0,0.35)"; for (let y = 0; y < H; y += 3) g.fillRect(0, y, W, 1) }
                else if (f.fin === "grid") { g.strokeStyle = "rgba(140,200,255,0.25)"; g.lineWidth = 1; for (let x = 0; x < W; x += 18) { g.beginPath(); g.moveTo(x + 0.5, 0); g.lineTo(x + 0.5, H); g.stroke() } for (let y = 0; y < H; y += 18) { g.beginPath(); g.moveTo(0, y + 0.5); g.lineTo(W, y + 0.5); g.stroke() } }
                else if (f.fin === "stripes") { g.fillStyle = "rgba(255,255,255,0.18)"; for (let x = -H; x < W; x += 28) { g.beginPath(); g.moveTo(x, H); g.lineTo(x + H, 0); g.lineTo(x + H + 14, 0); g.lineTo(x + 14, H); g.closePath(); g.fill() } }
                else if (f.fin === "carbon") { for (let y = 0; y < H; y += 8) for (let x = 0; x < W; x += 8) { g.fillStyle = ((x + y) / 8) % 2 ? "rgba(255,255,255,0.06)" : "rgba(0,0,0,0.2)"; g.fillRect(x, y, 8, 4); g.fillStyle = ((x + y) / 8) % 2 ? "rgba(0,0,0,0.2)" : "rgba(255,255,255,0.06)"; g.fillRect(x, y + 4, 8, 4) } }
                else if (f.fin === "metal") { for (let x = 0; x < W; x += 3) { g.fillStyle = "rgba(255,255,255,0.22)"; g.fillRect(x, 0, 1, H) } }
            }
        }
        Rectangle {   // CRT: a dark vignette
            anchors.fill: parent; visible: f.fin === "crt"; color: "transparent"
            gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.3) } GradientStop { position: 0.5; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.3) } }
        }
    }
    // borders: neon in the accent colour, outline in the text colour, soft and metal get a light edge
    Rectangle {
        anchors.fill: parent; radius: f.radius; color: "transparent"
        visible: ["neon", "outline", "neu", "metal", "frost"].indexOf(f.fin) >= 0
        border.width: f.fin === "neon" || f.fin === "outline" ? 2 : 1
        border.color: f.fin === "neon" ? f.accent : f.fin === "outline" ? Theme.text : Qt.rgba(1, 1, 1, f.fin === "frost" ? 0.45 : 0.3)
    }
}
