import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Bluetooth

// Live activity: a small pill inside the menu bar while music plays or a timer runs (nothing when idle);
// click it and it opens as a popover under the bar with the player and timers. Headphones that connect
// show a short card under the bar. (Notifications are banners: Banners.qml.)
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    anchors { top: true }
    implicitWidth: 640 * s
    implicitHeight: 280 * s
    // with the menu bar: -1 so it sits up in the bar itself (0 put it below the bar, over the windows' traffic lights)
    exclusiveZone: Prefs.showMenuBar ? -1 : Prefs.islandReserve ? Math.round(46 * s) : 0
    color: "transparent"
    // Overlay like the menu bar it sits in (a later surface stays above it); hidden over a full-screen app instead
    WlrLayershell.layer: WlrLayer.Overlay
    readonly property var ws: { const m = Hyprland.monitorFor(modelData); return m ? m.activeWorkspace : null }
    visible: !(ws && ws.hasFullscreen && ws.toplevels.values.some(t => ((t.lastIpcObject || {}).fullscreen | 0) & 2))
    WlrLayershell.namespace: "widgdows-island"
    HyprlandFocusGrab { active: ShellState.islandOpen; windows: [win]; onCleared: ShellState.closePopover("island") }
    mask: Region { item: win.mode === "idle" ? null : island; Region { item: null } }

    // Notch: push the pointer against the top of the screen and the island docks there as a notch
    // (on top of the menu bar and every app); move away and it floats again
    readonly property bool notched: Prefs.notch && (edgeHover.hovered || (stay.running || hov.hovered) && wasNotched)
    property bool wasNotched: false
    // with the menu bar it always hangs from the top edge, like the notch on a Mac
    readonly property bool hang: false   // the notch is gone: activities live inside the menu bar
    onNotchedChanged: { if (notched) wasNotched = true; else wasNotched = false }
    Timer { id: stay; interval: 700 }
    Item {
        id: edge
        anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width; height: 3
        HoverHandler { id: edgeHover; onHoveredChanged: if (!hovered) stay.restart() }
    }

    // short visits: a notification or headphones that just connected
    property var visit: null          // { kind: "note"|"phones", ... }
    Timer { id: visitEnd; interval: 5000; onTriggered: win.visit = null }
    function show(v, ms) { visit = v; visitEnd.interval = ms || 5000; visitEnd.restart() }
    Connections {
        target: Notifs
        function onArrived(n) {
            if (Prefs.mac || (Prefs.dnd && n.urgency !== 2)) return;   // the macOS layout shows banners (Banners.qml)
            win.show({ kind: "note", app: n.appName, title: n.summary, body: n.body, icon: n.appIcon, image: n.image, n: n }, 6000);
        }
    }
    Connections {
        target: Timers
        function onFinished(t) { if (!Prefs.mac) win.show({ kind: "note", app: "Timer", title: t.label + " is done", body: "", icon: "", image: "" }, 8000) }
    }
    Instantiator {   // headphones connecting
        model: Bluetooth.devices
        delegate: QtObject {
            required property var modelData
            property bool isOn: !!modelData && !!modelData.connected
            onIsOnChanged: if (isOn) win.show({ kind: "phones", name: modelData.name || modelData.deviceName, dev: modelData }, 4500)
        }
    }

    readonly property string mode: ShellState.islandOpen ? "open"
        : visit ? visit.kind
        : Player.playing && Timers.next ? "both"
        : Player.playing ? "music"
        : Timers.next ? "timer" : "idle"
    // pointing at the island makes it swell a little (more when it is a notch); clicking opens it
    readonly property bool swell: hov.hovered && ["idle", "music", "timer", "both"].indexOf(mode) >= 0
    readonly property size want: baseWant
    readonly property size baseWant: {
        switch (mode) {
        case "open": return Qt.size(480, Timers.list.length ? 250 : 206);
        case "note": return Qt.size(430, 78);
        case "phones": return Qt.size(330, 60);
        case "both": return Qt.size(330, Theme.barH - 6);
        case "music": return Qt.size(260, Theme.barH - 6);
        case "timer": return Qt.size(110, Theme.barH - 6);
        default: return win.notched ? Qt.size(230, 34) : Qt.size(180, Prefs.showMenuBar ? 28 : 34);
        }
    }

    Rectangle {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        // in the macOS layout it hangs from the top of the screen like a notch
        y: win.hang ? 0 : (["open", "note", "phones"].indexOf(win.mode) >= 0 ? Theme.barH + 6 : 3) * win.s
        opacity: win.mode === "idle" ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
        Behavior on y { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        width: win.want.width * win.s
        height: (win.want.height + (win.hang ? 4 : 0)) * win.s
        radius: Math.min(height / 2, Theme.r.popover * win.s)
        topLeftRadius: win.hang ? 0 : radius
        topRightRadius: win.hang ? 0 : radius
        color: Theme.a("#1c1c1e", 0.96)
        clip: true
        Behavior on width { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        Behavior on height { NumberAnimation { duration: Theme.dur; easing.type: Theme.ease } }
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler {
            onTapped: {
                if (win.mode === "note" && win.visit.n) { win.visit = null; Notifs.unread = 0; ShellState.toggleControls() }
                else if (!ShellState.justClosed("island")) ShellState.islandOpen = !ShellState.islandOpen;
            }
        }

        // idle: the time
        SystemClock { id: clk; precision: SystemClock.Minutes }
        Text {
            visible: opacity > 0; opacity: win.mode === "idle" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
            anchors.centerIn: parent
            text: Qt.formatTime(clk.date, Prefs.clock24 ? "HH:mm" : "h:mm") + "   " + Qt.formatDate(clk.date, "ddd d")
            color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.DemiBold
        }

        // compact: equaliser, the song (title, then artist), a divider and the time (and a running timer)
        Item {
            anchors.fill: parent; anchors.leftMargin: 10 * win.s; anchors.rightMargin: 10 * win.s
            visible: opacity > 0; opacity: ["music", "timer", "both"].indexOf(win.mode) >= 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
            Row {   // equaliser
                id: eq
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2 * win.s; height: 12 * win.s
                visible: win.mode !== "timer"
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        width: 3 * win.s; radius: 1.5 * win.s; color: "white"
                        anchors.bottom: parent.bottom
                        height: (Player.playing ? 6 : 4 + index * 2) * win.s
                        SequentialAnimation on height {
                            running: Player.playing; loops: Animation.Infinite
                            NumberAnimation { to: (7 + index * 1.5) * win.s; duration: 260 + index * 70; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 4 * win.s; duration: 300 + index * 50; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
            Glyph { visible: win.mode === "timer"; anchors.verticalCenter: parent.verticalCenter; name: "timer"; color: "#ff9f0a"; font.pixelSize: 12.5 * win.s }
            Row {
                visible: win.mode !== "timer"
                anchors.verticalCenter: parent.verticalCenter
                x: eq.width + 10 * win.s
                width: parent.width - x - right.width - 12 * win.s; clip: true
                spacing: 6 * win.s
                Text { id: songT; anchors.baseline: artT.baseline; text: Player.title; color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 12.5 * win.s; font.weight: Font.Bold
                       width: Math.min(implicitWidth, parent.width * 0.68); elide: Text.ElideRight }
                Text { id: artT; anchors.verticalCenter: parent.verticalCenter; text: Player.artist; color: Qt.rgba(1, 1, 1, 0.6); font.family: Theme.ui; font.pixelSize: 11 * win.s
                       width: Math.min(implicitWidth, parent.width - songT.width - 6 * win.s); elide: Text.ElideRight }
            }
            Row {
                id: right
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 10 * win.s
                Text {
                    visible: !!Timers.next; anchors.verticalCenter: parent.verticalCenter
                    text: Timers.next ? Timers.fmt(Timers.left(Timers.next)) : ""
                    color: "#ff9f0a"; font.family: Theme.ui; font.pixelSize: 12.5 * win.s; font.weight: Font.Bold; font.features: { "tnum": 1 }
                }
                Text {
                    visible: false; anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatTime(clk.date, Prefs.clock24 ? "HH:mm" : "h:mm")
                    color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 12.5 * win.s; font.weight: Font.Bold; font.features: { "tnum": 1 }
                }
            }
        }

        // a notification
        RowLayout {
            anchors.fill: parent; anchors.margins: 14 * win.s; spacing: 12 * win.s
            visible: opacity > 0; opacity: win.mode === "note" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
            ClippingRectangle {
                Layout.preferredWidth: 46 * win.s; Layout.preferredHeight: 46 * win.s; radius: 12 * win.s; color: "#2c2c2e"
                Image {
                    anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize.width: 96
                    source: !win.visit ? "" : win.visit.image ? win.visit.image : !win.visit.icon ? "" : win.visit.icon.startsWith("/") ? Walls.url(win.visit.icon) : win.visit.icon.indexOf("://") > 0 ? win.visit.icon : Quickshell.iconPath(win.visit.icon, true)
                }
                Glyph { anchors.centerIn: parent; name: "bell"; font.pixelSize: 22 * win.s; visible: !win.visit || (!win.visit.image && !win.visit.icon) }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: win.visit ? win.visit.title || win.visit.app || "" : ""; color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 14 * win.s; font.weight: Font.Bold }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: win.visit ? (win.visit.body || win.visit.app || "").replace(/<[^>]*>/g, "") : ""; color: Qt.rgba(1, 1, 1, 0.6); font.family: Theme.ui; font.pixelSize: 13 * win.s }
            }
        }

        // headphones connected
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 18 * win.s; anchors.rightMargin: 14 * win.s; spacing: 12 * win.s
            visible: opacity > 0; opacity: win.mode === "phones" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
            Glyph { name: "headphones"; font.pixelSize: 26 * win.s }
            Column {
                Layout.fillWidth: true
                Text { text: "Connected"; color: Qt.rgba(1, 1, 1, 0.6); font.family: Theme.ui; font.pixelSize: 11 * win.s }
                Text { width: parent.width; elide: Text.ElideRight; text: win.visit && win.visit.name ? win.visit.name : ""; color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 14 * win.s; font.weight: Font.DemiBold }
            }
            Ring {
                visible: !!(win.visit && win.visit.dev && win.visit.dev.batteryAvailable)
                implicitWidth: 34 * win.s; implicitHeight: implicitWidth; thickness: 4 * win.s; color: "#30d158"
                value: win.visit && win.visit.dev ? win.visit.dev.battery : 0
                label: win.visit && win.visit.dev ? Math.round(win.visit.dev.battery * 100) : ""
            }
        }

        // open: the player and timers
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 18 * win.s; spacing: 12 * win.s
            visible: opacity > 0; opacity: win.mode === "open" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.popOut } }
            RowLayout {
                spacing: 14 * win.s
                Vinyl { Layout.preferredWidth: 84 * win.s; Layout.preferredHeight: 84 * win.s; size: 84 * win.s; art: Player.art; spinning: Player.playing }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: Player.title || "Nothing playing"; color: "#f4f4f4"; font.family: Theme.ui; font.pixelSize: 16 * win.s; font.weight: Font.Bold }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: Player.artist || (Player.active ? Player.active.identity : "Open Spotify to play music"); color: Qt.rgba(1, 1, 1, 0.6); font.family: Theme.ui; font.pixelSize: 13 * win.s }
                    Item { Layout.preferredHeight: 6 * win.s }
                    Rectangle {
                        Layout.fillWidth: true; height: 4 * win.s; radius: 2 * win.s; color: Qt.rgba(1, 1, 1, 0.2)
                        Rectangle { height: parent.height; radius: parent.radius; color: "white"; width: Player.length > 0 ? parent.width * Math.min(1, Player.position / Player.length) : 0 }
                        TapHandler { onTapped: (e) => { if (Player.active && Player.active.canSeek && Player.length > 0) Player.active.position = e.position.x / parent.width * Player.length } }
                    }
                }
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter; spacing: 34 * win.s
                Glyph { name: "prev"; font.pixelSize: 28 * win.s; TapHandler { onTapped: Player.prev() } }
                Glyph { name: Player.playing ? "pause" : "play"; font.pixelSize: 36 * win.s; TapHandler { onTapped: Player.toggle() } }
                Glyph { name: "next"; font.pixelSize: 28 * win.s; TapHandler { onTapped: Player.next() } }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8 * win.s
                Glyph { name: "timer"; color: "#ff9f0a"; font.pixelSize: 18 * win.s }
                Repeater {
                    model: [1, 5, 10, 25]
                    Rectangle {
                        required property int modelData
                        Layout.fillWidth: true; implicitHeight: 28 * win.s; radius: height / 2; color: Qt.rgba(1, 0.62, 0.04, 0.2)
                        Text { anchors.centerIn: parent; text: modelData + " min"; color: "#ffb340"; font.family: Theme.ui; font.pixelSize: 12 * win.s; font.weight: Font.DemiBold }
                        TapHandler { onTapped: Timers.start(modelData) }
                    }
                }
            }
            Flow {
                Layout.fillWidth: true; spacing: 8 * win.s; visible: Timers.list.length > 0
                Repeater {
                    model: Timers.list
                    Rectangle {
                        required property var modelData
                        width: tl.implicitWidth + 34 * win.s; height: 28 * win.s; radius: height / 2; color: "#2c2c2e"
                        Text { id: tl; x: 12 * win.s; anchors.verticalCenter: parent.verticalCenter; text: Timers.fmt(Timers.left(modelData)); color: "#ff9f0a"; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                        Glyph { anchors.right: parent.right; anchors.rightMargin: 8 * win.s; anchors.verticalCenter: parent.verticalCenter; name: "close"; font.pixelSize: 14 * win.s; color: Qt.rgba(1, 1, 1, 0.6); TapHandler { onTapped: Timers.cancel(modelData.id) } }
                    }
                }
            }
        }
    }
}
