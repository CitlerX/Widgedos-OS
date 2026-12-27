import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Networking

// One of the Widgdows app's widgets (see AppKit.qml), drawn in Widgdows OS glass
Card {
    id: w
    readonly property string type: item && item.type ? item.type : "clock"
    readonly property var kind: Widgets.kind(type)
    readonly property var o: AppKit.opts(type, item)
    readonly property var v: AppKit.spec(type, o, item && item.id ? item.id : "preview")
    readonly property color acc: v.accent || Theme.accent
    implicitWidth: kind.w * s; implicitHeight: kind.h * s
    hue: v.plain ? "transparent" : Theme.hue(kind.hue || "system", 0.32)
    pad: 16
    Timer { interval: 100; running: !!w.v.fast; repeat: true; onTriggered: AppKit.poke() }
    function act(a) { if (item && item.id) AppKit.act(w.type, w.o, item.id, a) }

    component T: Text { color: w.fg; font.family: w.ui; elide: Text.ElideRight }
    component Btn: Rectangle {
        property string label
        property string action
        implicitWidth: Math.max(60 * w.s, bt.implicitWidth + 24 * w.s); implicitHeight: 30 * w.s; radius: height / 2
        color: bh.hovered ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.17)
        T { id: bt; anchors.centerIn: parent; text: parent.label; font.pixelSize: 14 * w.s; font.weight: Font.DemiBold }
        HoverHandler { id: bh; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: w.act(parent.action) }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: ({ stat: stat, rows: rows, list: list, text: textV, dots: dots, letters: letters, rings: rings, graph: graph, week: weekV, flip: flip,
            led: led, tear: tear, habit: habit, calc: calc, breathe: breathe, arc: arc, toggles: toggles, lyrics: lyrics, timetable: timetable, typo: typo,
            player: player, apps: appsV, sticky: sticky, mcal: mcal })[w.v.kind] || textV
    }

    // a big number with a line above and below, maybe a bar and buttons
    Component {
        id: stat
        ColumnLayout {
            spacing: 2 * w.s
            T { visible: !!w.v.top; Layout.fillWidth: true; text: w.v.top || ""; color: Theme.dim; font.pixelSize: 13 * w.s; font.weight: Font.DemiBold }
            Item { Layout.fillHeight: true }
            T {
                id: big
                Layout.fillWidth: true; text: w.v.big; wrapMode: (w.v.bigSize || 1) < 0.6 ? Text.Wrap : Text.NoWrap; maximumLineCount: 2
                font.pixelSize: Math.min(w.height * 0.34, 46 * w.s) * (w.v.bigSize || 1); font.weight: Font.Bold; font.features: { "tnum": 1 }
                color: w.v.accent || w.fg
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
                visible: !w.v.grad
            }
            Item {   // the gradient clock: the time filled with a colour gradient
                visible: !!w.v.grad; Layout.fillWidth: true; implicitHeight: gtxt.implicitHeight
                T { id: gtxt; text: w.v.big; font.pixelSize: Math.min(w.height * 0.42, 70 * w.s); font.weight: Font.Black; visible: false; layer.enabled: true }
                Rectangle {
                    id: grr; width: gtxt.implicitWidth; height: gtxt.implicitHeight; visible: false; layer.enabled: true
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: w.v.grad ? w.v.grad[0] : "white" } GradientStop { position: 1; color: w.v.grad ? w.v.grad[1] : "white" } }
                }
                MultiEffect { source: grr; width: grr.width; height: grr.height; maskEnabled: true; maskSource: gtxt }
            }
            T { visible: !!w.v.sub; Layout.fillWidth: true; text: w.v.sub || ""; color: Theme.dim; font.pixelSize: 13 * w.s; wrapMode: Text.Wrap; maximumLineCount: 2 }
            Rectangle {
                visible: w.v.bar !== undefined; Layout.fillWidth: true; Layout.topMargin: 4 * w.s; height: 6 * w.s; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.18)
                Rectangle { width: parent.width * Math.max(0, Math.min(1, w.v.bar || 0)); height: parent.height; radius: parent.radius; color: w.acc }
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                visible: !!w.v.buttons; spacing: 8 * w.s
                Repeater { model: w.v.buttons || []; Btn { required property var modelData; label: modelData[0]; action: modelData[1] } }
            }
        }
    }
    // rows: label left, value right (and a small note, maybe coloured)
    Component {
        id: rows
        ColumnLayout {
            spacing: 4 * w.s
            T { visible: !!w.v.title; text: w.v.title || ""; font.pixelSize: 15 * w.s; font.weight: Font.Bold; Layout.fillWidth: true }
            Repeater {
                model: w.v.rows || []
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: 8 * w.s
                    T { Layout.fillWidth: true; text: modelData.l; font.pixelSize: 14 * w.s }
                    T { visible: !!modelData.s && !modelData.pill; text: modelData.s || ""; color: modelData.c || Theme.dim; font.pixelSize: 12 * w.s }
                    T { text: modelData.r; font.pixelSize: 14 * w.s; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
                    Rectangle {
                        visible: !!modelData.pill; implicitWidth: 64 * w.s; implicitHeight: 20 * w.s; radius: 5 * w.s; color: modelData.c || "#636366"
                        T { anchors.centerIn: parent; text: modelData.s || ""; font.pixelSize: 11 * w.s; font.weight: Font.Bold }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
    // a list of headlines or messages
    Component {
        id: list
        ColumnLayout {
            spacing: 5 * w.s
            T { text: w.v.title || ""; font.pixelSize: 15 * w.s; font.weight: Font.Bold; Layout.fillWidth: true }
            T { visible: !(w.v.items || []).length && !!w.v.empty; text: w.v.empty || ""; color: Theme.dim; font.pixelSize: 13 * w.s }
            Repeater {
                model: w.v.items || []
                ColumnLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true; spacing: 0
                    T { Layout.fillWidth: true; text: modelData.a; font.pixelSize: 13 * w.s; font.weight: Font.DemiBold; maximumLineCount: 1 }
                    T { visible: !!modelData.b; Layout.fillWidth: true; text: modelData.b; color: Theme.dim; font.pixelSize: 12 * w.s; maximumLineCount: 1 }
                    TapHandler { enabled: !!w.v.click; onTapped: w.act(String(index)) }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: textV
        ColumnLayout {
            spacing: 4 * w.s
            T { visible: !!w.v.title; text: w.v.title || ""; color: Theme.dim; font.pixelSize: 13 * w.s; font.weight: Font.DemiBold; Layout.fillWidth: true }
            T { visible: !!w.v.big; text: w.v.big || ""; font.pixelSize: 26 * w.s; font.weight: Font.Bold; Layout.fillWidth: true }
            T { Layout.fillWidth: true; Layout.fillHeight: true; text: w.v.text || ""; wrapMode: Text.Wrap; font.pixelSize: 15 * w.s * (w.v.size || 1); verticalAlignment: Text.AlignVCenter }
            T { visible: !!w.v.sub; text: w.v.sub || ""; color: Theme.dim; font.pixelSize: 13 * w.s; Layout.alignment: Qt.AlignRight }
        }
    }
    Component {
        id: dots
        ColumnLayout {
            spacing: 6 * w.s
            Grid {
                id: g
                Layout.fillWidth: true; Layout.fillHeight: true
                columns: w.v.cols; spacing: (w.v.small ? 2.5 : 6) * w.s
                readonly property real cell: Math.min((width - (columns - 1) * spacing) / columns, (height - (Math.ceil(w.v.cells.length / columns) - 1) * spacing) / Math.ceil(w.v.cells.length / columns))
                Repeater {
                    model: w.v.cells
                    Rectangle {
                        required property int modelData
                        width: g.cell; height: width; radius: width / 2
                        color: modelData === 2 ? w.acc : modelData ? w.fg : Qt.rgba(1, 1, 1, 0.16)
                    }
                }
            }
            T { visible: !!w.v.sub; text: w.v.sub || ""; color: Theme.dim; font.pixelSize: 13 * w.s }
        }
    }
    Component {
        id: letters
        Grid {
            id: lg
            columns: 11
            readonly property real cw: width / 11
            Repeater {
                model: w.v.rows.join("").split("")
                Text {
                    required property string modelData
                    required property int index
                    width: lg.cw; height: lg.height / 10
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    text: modelData; font.family: w.ui; font.pixelSize: lg.cw * 0.62; font.weight: w.v.on[index] ? Font.Black : Font.Normal
                    color: w.v.on[index] ? w.fg : Qt.rgba(1, 1, 1, 0.18)
                }
            }
        }
    }
    Component {
        id: rings
        RowLayout {
            spacing: 8 * w.s
            Repeater {
                model: w.v.rings
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: 6 * w.s
                    Ring {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: Math.min(w.width / w.v.rings.length - 20 * w.s, w.height - 60 * w.s); implicitHeight: implicitWidth
                        thickness: implicitWidth * 0.1; value: modelData.v; color: modelData.c; icon: modelData.icon || ""
                        label: modelData.icon ? "" : Math.round(modelData.v * 100) + "%"
                    }
                    T { Layout.alignment: Qt.AlignHCenter; text: modelData.l; color: Theme.dim; font.pixelSize: 12 * w.s; font.weight: Font.DemiBold }
                }
            }
        }
    }
    Component {
        id: graph
        ColumnLayout {
            T { text: w.v.title; font.pixelSize: 14 * w.s; font.weight: Font.Bold }
            Canvas {
                id: cv
                Layout.fillWidth: true; Layout.fillHeight: true
                Connections { target: AppKit; function onTickChanged() { cv.requestPaint() } }
                onPaint: {
                    const g = getContext("2d"); g.reset();
                    for (const s of w.v.series) {
                        const n = 60, vs = s.vals; if (vs.length < 2) continue;
                        g.beginPath();
                        vs.forEach((v, i) => { const x = (i + n - vs.length) * width / (n - 1), y = height - v * height; if (i) g.lineTo(x, y); else g.moveTo(x, y) });
                        g.strokeStyle = s.c; g.lineWidth = 2 * w.s; g.stroke();
                        g.lineTo(width, height); g.lineTo((n - vs.length) * width / (n - 1), height); g.closePath();
                        g.fillStyle = Qt.rgba(Qt.color(s.c).r, Qt.color(s.c).g, Qt.color(s.c).b, 0.18); g.fill();
                    }
                }
            }
        }
    }
    Component {
        id: weekV
        RowLayout {
            spacing: 4 * w.s
            readonly property date d: AppKit.now
            readonly property int td: (d.getDay() + 6) % 7
            Repeater {
                model: 7
                Rectangle {
                    required property int index
                    readonly property date day: new Date(parent.d.getFullYear(), parent.d.getMonth(), parent.d.getDate() - parent.td + index)
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 10 * w.s
                    color: index === parent.td ? w.acc : Qt.rgba(1, 1, 1, 0.08)
                    Column {
                        anchors.centerIn: parent; spacing: 2 * w.s
                        T { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(parent.parent.day, "ddd"); font.pixelSize: 11 * w.s; opacity: 0.8 }
                        T { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.day.getDate(); font.pixelSize: 20 * w.s; font.weight: Font.Bold }
                    }
                }
            }
        }
    }
    Component {
        id: flip
        RowLayout {
            spacing: 6 * w.s
            Repeater {
                model: w.v.digits.split("")
                Rectangle {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.rightMargin: index === 1 || index === 3 ? 8 * w.s : 0
                    radius: 10 * w.s; color: "#1c1c1e"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.08)
                    Text { anchors.centerIn: parent; text: parent.modelData; color: "#f2f2f2"; font.family: w.ui; font.pixelSize: Math.min(parent.height * 0.7, parent.width * 1.05); font.weight: Font.Bold }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2 * w.s; color: Qt.rgba(0, 0, 0, 0.6) }
                }
            }
        }
    }
    Component {
        id: led
        Item {
            id: ledRoot
            readonly property real dot: (height - 12 * w.s) / 7 - 2 * w.s
            readonly property var font5x7: ({ "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"], "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"], "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
                "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"], "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"], "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
                "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"], "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"], "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
                "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"], ":": ["0", "1", "1", "0", "1", "1", "0"] })
            Row {
                anchors.centerIn: parent; spacing: parent.height * 0.08
                Repeater {
                    model: w.v.text.split("")
                    Grid {
                        required property string modelData
                        readonly property var g: ledRoot.font5x7[modelData] || ledRoot.font5x7["0"]
                        columns: g[0].length; spacing: 2 * w.s
                        Repeater {
                            model: g.join("").split("")
                            Rectangle { required property string modelData; width: ledRoot.dot; height: width; radius: width / 2; color: modelData === "1" ? "#ff3b30" : Qt.rgba(1, 0.23, 0.19, 0.12) }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: tear
        ColumnLayout {
            spacing: 0
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 34 * w.s; radius: 8 * w.s; color: "#ff3b30"
                T { anchors.centerIn: parent; text: Qt.formatDate(AppKit.now, "MMMM").toUpperCase(); font.pixelSize: 14 * w.s; font.weight: Font.Bold; color: "white" }
            }
            T { Layout.alignment: Qt.AlignHCenter; text: AppKit.now.getDate(); font.pixelSize: w.height * 0.42; font.weight: Font.Bold }
            T { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDate(AppKit.now, "dddd"); color: Theme.dim; font.pixelSize: 15 * w.s }
        }
    }
    Component {
        id: habit
        ColumnLayout {
            id: hb
            spacing: 5 * w.s
            readonly property var names: AppKit.lines(w.o.habits).slice(0, 5)
            readonly property var dayList: { const out = []; for (let i = 6; i >= 0; i--) { const x = new Date(AppKit.now); x.setDate(x.getDate() - i); out.push(Qt.formatDate(x, "yyyy-MM-dd")) } return out }
            RowLayout {
                Item { Layout.fillWidth: true }
                Repeater { model: hb.dayList; T { required property string modelData; Layout.preferredWidth: 17 * w.s; horizontalAlignment: Text.AlignHCenter; text: Qt.formatDate(new Date(modelData + "T12:00:00"), "ddd").charAt(0); color: Theme.dim; font.pixelSize: 11 * w.s } }
            }
            Repeater {
                model: hb.names
                RowLayout {
                    id: hr
                    required property string modelData
                    T { Layout.fillWidth: true; Layout.minimumWidth: 70 * w.s; text: modelData; font.pixelSize: 14 * w.s }
                    Repeater {
                        model: hb.dayList
                        Rectangle {
                            required property string modelData
                            readonly property bool done: ((w.o.done || {})[hr.modelData] || []).indexOf(modelData) >= 0
                            width: 17 * w.s; height: width; radius: width / 2
                            color: done ? "#30d158" : "transparent"; border.width: 1.5 * w.s; border.color: done ? "#30d158" : Qt.rgba(1, 1, 1, 0.3)
                            TapHandler { onTapped: if (w.item.id) AppKit.habitToggle(w.item.id, w.o, hr.modelData, modelData) }
                        }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: calc
        ColumnLayout {
            spacing: 6 * w.s
            T { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; text: w.v.display; font.pixelSize: 34 * w.s; font.weight: Font.Light; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12 }
            GridLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; columns: 4; rowSpacing: 6 * w.s; columnSpacing: 6 * w.s
                Repeater {
                    model: ["C", "⌫", "%", "/", "7", "8", "9", "*", "4", "5", "6", "-", "1", "2", "3", "+", "0", ".", "()", "="]
                    Rectangle {
                        required property string modelData
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: height / 2
                        color: "/*-+=".indexOf(modelData) >= 0 ? "#ff9f0a" : "C⌫%()".indexOf(modelData) >= 0 ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.14)
                        opacity: ct.pressed ? 0.6 : 1
                        T { anchors.centerIn: parent; text: modelData === "*" ? "×" : modelData === "/" ? "÷" : modelData; font.pixelSize: 18 * w.s; font.weight: Font.DemiBold }
                        TapHandler { id: ct; onTapped: w.act(modelData) }
                    }
                }
            }
        }
    }
    Component {
        id: breathe
        Item {
            Rectangle {
                id: orb
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height) * 0.4; height: width; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: "#64d2ff" } GradientStop { position: 1; color: "#5e5ce6" } }
                SequentialAnimation on scale {
                    loops: Animation.Infinite; running: true
                    NumberAnimation { to: 2.1; duration: 4000; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 2000 }
                    NumberAnimation { to: 1; duration: 6000; easing.type: Easing.InOutSine }
                }
            }
            T { anchors.centerIn: parent; text: orb.scale > 1.9 ? "Hold" : (orb.scale > 1.05 ? "Breathe" : "Rest"); font.pixelSize: 15 * w.s; font.weight: Font.DemiBold }
        }
    }
    Component {
        id: arc
        ColumnLayout {
            T { text: w.v.title; font.pixelSize: 14 * w.s; font.weight: Font.Bold }
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Qt.rgba(1, 1, 1, 0.3); strokeWidth: 2 * w.s; fillColor: "transparent"; strokeStyle: ShapePath.DashLine; dashPattern: [3, 3]
                        startX: 0; startY: parent.height
                        PathQuad { x: parent.width; y: parent.height; controlX: parent.width / 2; controlY: -parent.height * 0.8 }
                    }
                }
                Rectangle {   // the sun on the arc
                    readonly property real p: Math.max(0, Math.min(1, w.v.p))
                    visible: w.v.p >= 0 && w.v.p <= 1
                    width: 18 * w.s; height: width; radius: width / 2; color: "#ffd60a"
                    x: p * parent.width - width / 2
                    y: parent.height * ((1 - p) * (1 - p) + p * p) - 1.6 * parent.height * p * (1 - p) - height / 2
                }
            }
            RowLayout {
                T { text: "↑ " + w.v.left; font.pixelSize: 12 * w.s; color: Theme.dim }
                Item { Layout.fillWidth: true }
                T { text: w.v.sub; font.pixelSize: 12 * w.s }
                Item { Layout.fillWidth: true }
                T { text: "↓ " + w.v.right; font.pixelSize: 12 * w.s; color: Theme.dim }
            }
        }
    }
    Component {
        id: toggles
        RowLayout {
            spacing: 10 * w.s
            Repeater {
                model: [
                    { icon: Networking.wifiEnabled ? "wifi" : "wifiOff", on: Networking.wifiEnabled, name: "Wi-Fi", f: () => Networking.wifiEnabled = !Networking.wifiEnabled },
                    { icon: "bluetooth", on: !!(Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled), name: "Bluetooth", f: () => { if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled } },
                    { icon: "moon", on: Prefs.nightShift, name: "Night", f: () => { Prefs.nightShift = !Prefs.nightShift; Quickshell.execDetached(["sh", "-c", Prefs.nightShift ? "pkill hyprsunset; hyprsunset -t 4200 >/dev/null 2>&1 &" : "pkill hyprsunset"]) } },
                    { icon: AppKit.muted ? "mute" : "volume", on: !AppKit.muted, name: "Sound", f: () => { if (AppKit.sink && AppKit.sink.audio) AppKit.sink.audio.muted = !AppKit.sink.audio.muted } }
                ]
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: 6 * w.s
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 52 * w.s; height: width; radius: width / 2
                        color: modelData.on ? Theme.accent : Qt.rgba(1, 1, 1, 0.16)
                        Glyph { anchors.centerIn: parent; name: modelData.icon; font.pixelSize: 24 * w.s }
                        TapHandler { onTapped: modelData.f() }
                    }
                    T { Layout.alignment: Qt.AlignHCenter; text: modelData.name; font.pixelSize: 12 * w.s; color: Theme.dim }
                }
            }
        }
    }
    Component {
        id: lyrics
        ColumnLayout {
            readonly property var r: Player.title ? Feeds.get("lyrics", Player.artist + "|" + Player.title + "|" + Math.round(Player.length)) : null
            readonly property var ls: {
                if (!r || !r.syncedLyrics) return [];
                return r.syncedLyrics.split("\n").map(l => { const m = /^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/.exec(l); return m ? { t: +m[1] * 60 + +m[2], s: m[3] } : null }).filter(x => x);
            }
            readonly property int at: { const p = Player.position; let i = -1; for (let j = 0; j < ls.length; j++) if (ls[j].t <= p) i = j; return i }
            spacing: 6 * w.s
            T { Layout.fillWidth: true; text: !Player.title ? "Nothing playing" : !parent.ls.length ? (r === undefined ? "…" : "No lyrics for this song") : parent.at > 0 ? parent.ls[parent.at - 1].s : ""; color: Theme.dim; font.pixelSize: 14 * w.s; horizontalAlignment: Text.AlignHCenter }
            T { Layout.fillWidth: true; text: parent.at >= 0 && parent.ls.length ? parent.ls[parent.at].s : ""; font.pixelSize: 20 * w.s; font.weight: Font.Bold; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter }
            T { Layout.fillWidth: true; text: parent.ls.length && parent.at + 1 < parent.ls.length ? parent.ls[parent.at + 1].s : ""; color: Theme.dim; font.pixelSize: 14 * w.s; horizontalAlignment: Text.AlignHCenter }
        }
    }
    Component {
        id: timetable
        ColumnLayout {
            readonly property var day: ["", "mon", "tue", "wed", "thu", "fri", ""][AppKit.now.getDay()]
            readonly property var lessons: day ? AppKit.lines(String(w.o[day] || "").replace(/,/g, "\n")).map(l => { const m = /^(\d\d:\d\d)-(\d\d:\d\d)\s+(.*)$/.exec(l); return m ? { a: m[1], b: m[2], n: m[3] } : null }).filter(x => x) : []
            readonly property string hhmm: Qt.formatTime(AppKit.now, "HH:mm")
            spacing: 4 * w.s
            T { text: Qt.formatDate(AppKit.now, "dddd"); font.pixelSize: 15 * w.s; font.weight: Font.Bold }
            T { visible: !parent.lessons.length; text: "No school today"; color: Theme.dim; font.pixelSize: 14 * w.s }
            Repeater {
                model: parent.lessons
                Rectangle {
                    required property var modelData
                    readonly property bool nowOn: parent.hhmm >= modelData.a && parent.hhmm < modelData.b
                    Layout.fillWidth: true; implicitHeight: 32 * w.s; radius: 8 * w.s
                    color: nowOn ? w.acc : Qt.rgba(1, 1, 1, 0.08); opacity: parent.hhmm >= modelData.b ? 0.5 : 1
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10 * w.s; anchors.rightMargin: 10 * w.s
                        T { Layout.fillWidth: true; text: modelData.n; font.pixelSize: 14 * w.s; font.weight: Font.DemiBold }
                        T { text: modelData.a + "–" + modelData.b; font.pixelSize: 12 * w.s; color: nowOn ? "white" : Theme.dim }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: typo
        ColumnLayout {
            spacing: -6 * w.s
            T { text: w.v.a; font.pixelSize: w.height * 0.3; font.weight: Font.Black; Layout.fillWidth: true; fontSizeMode: Text.HorizontalFit }
            T { text: w.v.b; font.pixelSize: w.height * 0.24; font.weight: Font.Light; color: Theme.dim; Layout.fillWidth: true; fontSizeMode: Text.HorizontalFit }
        }
    }
    // the app's Player: cover, song, a progress bar and the buttons
    Component {
        id: player
        RowLayout {
            spacing: 14 * w.s
            Rectangle {
                Layout.preferredWidth: w.height - 2 * w.pad * w.s; Layout.preferredHeight: Layout.preferredWidth; radius: 12 * w.s; color: Qt.rgba(1, 1, 1, 0.12); clip: true
                Image { anchors.fill: parent; source: Player.art; fillMode: Image.PreserveAspectCrop; visible: !!Player.art; asynchronous: true }
                Glyph { anchors.centerIn: parent; visible: !Player.art; name: "music"; font.pixelSize: 34 * w.s; color: Theme.dim }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 3 * w.s
                T { Layout.fillWidth: true; text: Player.title || "Nothing playing"; font.pixelSize: 16 * w.s; font.weight: Font.Bold }
                T { Layout.fillWidth: true; text: Player.artist; color: Theme.dim; font.pixelSize: 13 * w.s }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6 * w.s
                    T { text: Player.fmt(Player.position); color: Theme.dim; font.pixelSize: 11 * w.s; font.features: { "tnum": 1 } }
                    Rectangle {
                        Layout.fillWidth: true; height: 4 * w.s; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.18)
                        Rectangle { width: parent.width * (Player.length > 0 ? Math.min(1, Player.position / Player.length) : 0); height: parent.height; radius: parent.radius; color: w.fg }
                    }
                    T { text: Player.fmt(Player.length); color: Theme.dim; font.pixelSize: 11 * w.s; font.features: { "tnum": 1 } }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter; spacing: 18 * w.s
                    Repeater {
                        model: [["prev", () => Player.prev()], [Player.playing ? "pause" : "play", () => Player.toggle()], ["next", () => Player.next()]]
                        Glyph {
                            required property var modelData
                            name: modelData[0]; color: w.fg; font.pixelSize: 24 * w.s
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: parent.modelData[1]() }
                        }
                    }
                }
            }
        }
    }
    // app shortcuts: icons that open the apps
    Component {
        id: appsV
        Row {
            id: ar
            spacing: 8 * w.s
            readonly property var apps: w.v.ids.map(id => DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id)).filter(e => !!e).slice(0, 8)
            readonly property real cell: Math.min(60 * w.s, (width - (apps.length - 1) * spacing) / Math.max(1, apps.length))   // all on one row
            topPadding: Math.max(0, (height - cell * 0.72 - 20 * w.s) / 2)
            T { visible: !w.v.ids.length; text: "Add apps in this widget's settings"; color: Theme.dim; font.pixelSize: 13 * w.s }
            Repeater {
                model: ar.apps
                Column {
                    required property var modelData
                    width: ar.cell; spacing: 4 * w.s
                    IconImage { anchors.horizontalCenter: parent.horizontalCenter; implicitSize: ar.cell * 0.72; asynchronous: true; source: Quickshell.iconPath(modelData.icon, "application-x-executable") }
                    T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.name; font.pixelSize: 11 * w.s }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { enabled: !Widgets.editing; onTapped: modelData.execute() }
                }
            }
        }
    }
    // a yellow sticky note
    Component {
        id: sticky
        Item {
            Rectangle { anchors.fill: parent; anchors.margins: -w.pad * w.s; radius: 6 * w.s; color: "#ffe36e"; rotation: -1.5; antialiasing: true }
            Text { anchors.fill: parent; text: w.v.text || ""; color: "#3b3200"; font.family: w.ui; font.pixelSize: 16 * w.s; wrapMode: Text.Wrap; elide: Text.ElideRight; rotation: -1.5 }
        }
    }
    // the macOS calendar: today on the left, the month on the right
    Component {
        id: mcal
        RowLayout {
            spacing: 14 * w.s
            readonly property var d: AppKit.now
            readonly property int first: (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7
            readonly property int count: new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
            ColumnLayout {
                Layout.preferredWidth: 90 * w.s; spacing: 0
                T { text: Qt.formatDate(parent.parent.d, "dddd").toUpperCase(); color: "#ff453a"; font.pixelSize: 12 * w.s; font.weight: Font.Bold }
                T { text: parent.parent.d.getDate(); font.pixelSize: 44 * w.s; font.weight: Font.Bold }
                Item { Layout.fillHeight: true }
                T { text: "No events today"; color: Theme.dim; font.pixelSize: 11 * w.s; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 2 }
            }
            ColumnLayout {
                id: mg
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 2 * w.s
                readonly property var d: parent.d
                T { text: Qt.formatDate(mg.d, "MMMM").toUpperCase(); color: "#ff453a"; font.pixelSize: 11 * w.s; font.weight: Font.Bold }
                Grid {
                    Layout.fillWidth: true; columns: 7; rowSpacing: 0; columnSpacing: 0
                    Repeater {
                        model: 7 + mg.parent.first + mg.parent.count
                        Item {
                            required property int index
                            readonly property int day: index - 7 - mg.parent.first + 1
                            width: mg.width / 7; height: 15 * w.s
                            Rectangle { anchors.centerIn: parent; visible: parent.day === mg.d.getDate(); width: 17 * w.s; height: width; radius: width / 2; color: "#ff453a" }
                            T {
                                anchors.centerIn: parent; font.pixelSize: 10 * w.s; font.weight: index < 7 ? Font.Bold : Font.Normal
                                color: index < 7 ? Theme.dim : w.fg
                                text: index < 7 ? Qt.formatDate(new Date(2024, 0, 1 + index), "ddd").charAt(0) : parent.day >= 1 ? parent.day : ""
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
    }
}
