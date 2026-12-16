import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

// PulseBar: the dock. Apps, the windows you minimized (as live thumbnails) and small live widgets:
// what's playing, keyboard layout, battery, clock, notifications and Controls.
PanelWindow {
    id: bar
    required property ShellScreen modelData
    screen: modelData
    readonly property real s: Math.max(0.6, (modelData ? modelData.height : 1080) / 1080)
    readonly property real u: 50 * s * Prefs.dockScale
    property bool reveal: false
    readonly property bool hidden: Prefs.barAutoHide && !reveal && !ShellState.groveOpen && !ShellState.controlsOpen
    Timer { id: hideLater; interval: 900; onTriggered: if (!hot.hovered && !edgeHover.hovered) bar.reveal = false }
    anchors { bottom: true; left: true; right: true }
    implicitHeight: u * 2.4 + 30 * s
    exclusiveZone: Prefs.barAutoHide ? 0 : Math.round(u + 34 * s)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "widgdows-pulsebar"
    mask: Region { item: pill; Region { item: edge } }

    // which apps: pinned ones, then anything else that has a window open
    function owns(entry, t) {
        if (!entry || !t) return false;
        const c = String(Hypr.appId(t)).toLowerCase();
        if (!c) return false;
        if (c === String(entry.id).toLowerCase() || c === String(entry.startupClass).toLowerCase()) return true;
        return DesktopEntries.heuristicLookup(c) === entry;
    }
    readonly property var apps: {
        DesktopEntries.applications.values;   // look again once the app list has loaded (pinned apps were missing at login)
        const out = [];
        const wins = Hypr.windows.filter(t => !Hypr.isMinimized(t));
        for (const id of Prefs.pinned) {
            const e = DesktopEntries.byId(id);
            if (e) out.push({ entry: e, wins: wins.filter(t => bar.owns(e, t)) });
        }
        for (const t of wins) {
            if (out.some(a => a.wins.indexOf(t) >= 0)) continue;
            const e = Hypr.entry(t);
            const have = e ? out.find(a => a.entry === e) : null;
            if (have) have.wins.push(t);
            else if (e) out.push({ entry: e, wins: [t] });
        }
        return out;
    }

    // where a minimized window lands (screen coordinates): just before the second divider
    function slot() {
        const p = sep2.mapToItem(null, 0, 0);
        return Qt.rect(p.x - bar.u * 1.5, (screen ? screen.height : 1080) - bar.height + p.y, bar.u * 1.45, bar.u * 0.8);
    }
    Component.onCompleted: { const b = ShellState.bars; b[modelData.name] = bar; ShellState.bars = b }

    Item {   // a thin strip at the very bottom that brings the bar back when it is hidden
        id: edge
        anchors.bottom: parent.bottom; width: parent.width; height: 3
        HoverHandler { id: edgeHover; onHoveredChanged: if (hovered) bar.reveal = true; else hideLater.restart() }
    }
    Item {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: bar.hidden ? -(height + 10 * bar.s) : 12 * bar.s
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        width: row.width + 22 * bar.s
        height: bar.u + 18 * bar.s
        HoverHandler { id: hot; onHoveredChanged: if (hovered) bar.reveal = true; else hideLater.restart() }
        HoverHandler { id: track; onPointChanged: if (hovered) row.mx = point.position.x - row.x; onHoveredChanged: if (!hovered) row.mx = -9999 }
        GlassPanel { anchors.fill: parent; radius: Prefs.mac ? 20 * bar.s : height / 2.4; bezel: 22 * bar.s; fill: Prefs.mac ? 0.5 : 0.42; tint: 0.08 }
        Rectangle { visible: Prefs.mac; anchors.fill: parent; radius: 20 * bar.s; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.2) }

        Row {
            id: row
            property real mx: -9999
            anchors.bottom: parent.bottom; anchors.bottomMargin: 9 * bar.s
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6 * bar.s

            // the Widgets panel (like the Windows 11 widgets button)
            BarItem {
                visible: !Prefs.mac
                u: bar.u; mouseX: row.mx; magnify: Prefs.dockMagnify; tip: "Widgets"
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3 * bar.s; radius: width * 0.28
                    gradient: Gradient { GradientStop { position: 0; color: "#64d2ff" } GradientStop { position: 1; color: "#0a84ff" } }
                    Glyph { anchors.centerIn: parent; name: "widgets"; font.pixelSize: parent.width * 0.55; color: "white" }
                }
                onClicked: ShellState.toggleBoard()
            }
            component AppIcon: BarItem {
                    id: app
                    required property var modelData
                    readonly property bool active: modelData.wins.some(t => t.activated)
                    u: bar.u; mouseX: row.mx; magnify: Prefs.dockMagnify; tip: modelData.entry.name
                    IconImage { anchors.fill: parent; anchors.margins: 2 * bar.s; source: Quickshell.iconPath(app.modelData.entry.icon, "application-x-executable"); asynchronous: true }
                    Rectangle {   // running
                        visible: app.modelData.wins.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.bottom; anchors.topMargin: 2 * bar.s
                        // macOS layout: one small dot; Orchard: a bar that grows for the app in front
                        width: (Prefs.mac ? 4 : (app.active ? 14 : 5)) * bar.s; height: 4 * bar.s; radius: height / 2
                        color: Prefs.mac ? Qt.rgba(1, 1, 1, 0.85) : (app.active ? Theme.accent : Qt.rgba(1, 1, 1, 0.75))
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                    onClicked: {
                        const w = modelData.wins;
                        if (!w.length) { app.hopOnce(); modelData.entry.execute(); return }
                        const i = w.findIndex(t => t.activated);
                        if (i >= 0 && w.length === 1 && !Prefs.mac) Hypr.minimize(w[0]);   // macOS: the dock never minimizes
                        else Hypr.focus(w[(i + 1) % w.length]);
                    }
                    onMiddleClicked: { app.hopOnce(); modelData.entry.execute() }
                    // the Windows-style menu: open, pin to taskbar / Start, close
                    onRightClicked: (x, y) => ShellState.showAppMenu(modelData.entry, modelData.wins, app, x, y, bar.screen, bar.screen.height - bar.height)
                }
            Repeater {   // macOS layout: Files first, like Finder
                model: Prefs.mac ? bar.apps.slice(0, 1) : []
                AppIcon {}
            }
            // Grove (all apps)
            BarItem {
                u: bar.u; mouseX: row.mx; magnify: Prefs.dockMagnify; tip: Prefs.mac ? "Apps" : "Grove"
                Rectangle {
                    visible: !Prefs.mac
                    anchors.fill: parent; anchors.margins: 3 * bar.s; radius: width * 0.28
                    gradient: Gradient { GradientStop { position: 0; color: "#7ad97a" } GradientStop { position: 1; color: "#2f9e5b" } }
                    Glyph { anchors.centerIn: parent; name: "grid"; font.pixelSize: parent.width * 0.55; color: "white" }
                }
                Rectangle {   // the macOS layout's Apps icon: a slate tile with nine coloured dots
                    visible: Prefs.mac
                    anchors.fill: parent; anchors.margins: 3 * bar.s; radius: width * 0.24
                    gradient: Gradient { GradientStop { position: 0; color: "#5a6372" } GradientStop { position: 1; color: "#2b303a" } }
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
                    Grid {
                        anchors.centerIn: parent; columns: 3; spacing: parent.width * 0.08
                        Repeater {
                            model: ["#ff5f57", "#febc2e", "#28c840", "#5ac8fa", "#0a84ff", "#bf5af2", "#ff375f", "#ff9f0a", "#30d158"]
                            Rectangle { required property string modelData; width: parent.parent.width * 0.17; height: width; radius: width * 0.3; color: modelData }
                        }
                    }
                }
                onClicked: ShellState.toggleGrove()
            }
            Repeater {   // macOS layout: the app after the Apps button starts the row (Files, like Finder)
                model: Prefs.mac ? bar.apps.slice(1) : bar.apps
                AppIcon {}
            }
            Rectangle { visible: Hypr.minimized.length > 0; width: 1; height: bar.u * 0.8; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.2) }
            // minimized windows, shown as small live pictures of themselves
            Repeater {
                model: Hypr.minimized
                BarItem {
                    id: mini
                    required property var modelData
                    u: bar.u; mouseX: row.mx; magnify: Prefs.dockMagnify; tip: modelData.title
                    baseW: bar.u * 1.45
                    ClippingRectangle {
                        anchors.fill: parent; radius: 8 * bar.s; color: Qt.rgba(1, 1, 1, 0.08)
                        ScreencopyView {
                            anchors.fill: parent
                            captureSource: mini.modelData.wayland
                            live: false
                            constraintSize: Qt.size(width, height)
                        }
                    }
                    IconImage {
                        width: 20 * bar.s; height: width; anchors.right: parent.right; anchors.bottom: parent.bottom
                        source: { const e = Hypr.entry(mini.modelData); return Quickshell.iconPath(e ? e.icon : "", "application-x-executable") }
                    }
                    onClicked: Hypr.restore(modelData)
                    onMiddleClicked: Hypr.close(modelData)
                }
            }
            // kept in place (only hidden): minimized windows land by it
            Rectangle { id: sep2; opacity: Prefs.mac || !Prefs.showMenuBar || !!Player.active ? 1 : 0; width: 1; height: bar.u * 0.8; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.2) }

            // live widgets
            BarItem {   // what's playing
                visible: !!Player.active && !Prefs.mac
                u: bar.u; mouseX: row.mx; magnify: false; tip: Player.title
                baseW: nowRow.implicitWidth + 8 * bar.s
                Row {
                    id: nowRow; anchors.verticalCenter: parent.verticalCenter; spacing: 8 * bar.s
                    Vinyl { size: bar.u * 0.86; art: Player.art; spinning: Player.playing; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { width: Math.min(implicitWidth, 150 * bar.s); elide: Text.ElideRight; text: Player.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * bar.s; font.weight: Font.DemiBold }
                        Text { width: Math.min(implicitWidth, 150 * bar.s); elide: Text.ElideRight; text: Player.artist; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * bar.s }
                    }
                }
                onClicked: Player.toggle()
                onRightClicked: Player.next()
            }
            BarItem {   // keyboard layout: EN English (click to switch)
                visible: !Prefs.showMenuBar
                u: bar.u; mouseX: row.mx; magnify: false; tip: "Switch keyboard (Alt+Shift)"
                baseW: kbCol.implicitWidth + 16 * bar.s
                Column {
                    id: kbCol; anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.layout; color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * bar.s; font.weight: Font.Bold }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.layoutName; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11 * bar.s }
                }
                onClicked: Sys.nextLayout()
            }
            BarItem {   // battery
                visible: Sys.hasBattery && !Prefs.showMenuBar
                u: bar.u; mouseX: row.mx; magnify: false; tip: Math.round(Sys.battery * 100) + "%" + (Sys.charging ? ", charging" : "")
                baseW: bar.u * 0.8
                Ring { anchors.centerIn: parent; width: bar.u * 0.66; height: width; thickness: 4 * bar.s; value: Sys.battery; icon: Sys.charging ? "charging" : ""; label: Math.round(Sys.battery * 100); color: Sys.battery < 0.2 ? "#ff453a" : "#30d158" }
                onClicked: ShellState.openSettings("battery")
            }
            BarItem {   // clock
                visible: !Prefs.showMenuBar   // the menu bar has them in one button
                u: bar.u; mouseX: row.mx; magnify: false
                baseW: clockCol.implicitWidth + 16 * bar.s
                SystemClock { id: clk; precision: SystemClock.Minutes }
                Column {
                    id: clockCol; anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clk.date, Prefs.clock24 ? "HH:mm" : "h:mm AP"); color: Theme.text; font.family: Theme.ui; font.pixelSize: 15 * bar.s; font.weight: Font.Bold }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clk.date, "ddd d MMM"); color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11 * bar.s }
                }
                onClicked: ShellState.toggleControls()
            }
            BarItem {   // notifications
                visible: !Prefs.showMenuBar   // the menu bar has them in one button
                u: bar.u; mouseX: row.mx; magnify: false; tip: Prefs.dnd ? "Do not disturb" : (Notifs.list.length + " notifications")
                baseW: bar.u * 0.75
                Glyph { anchors.centerIn: parent; name: Prefs.dnd ? "bellOff" : "bell"; font.pixelSize: bar.u * 0.46 }
                Rectangle {
                    visible: Notifs.unread > 0
                    x: parent.width * 0.55; y: parent.height * 0.12
                    width: Math.max(height, badge.implicitWidth + 8); height: 18 * bar.s; radius: height / 2; color: "#ff453a"
                    Text { id: badge; anchors.centerIn: parent; text: Notifs.unread; color: "white"; font.family: Theme.ui; font.pixelSize: 11 * bar.s; font.weight: Font.Bold }
                }
                onClicked: { Notifs.unread = 0; ShellState.toggleControls() }
            }
            BarItem {   // Controls
                visible: !Prefs.showMenuBar   // the menu bar has them in one button
                u: bar.u; mouseX: row.mx; magnify: false; tip: "Controls"
                baseW: bar.u * 0.75
                Glyph { anchors.centerIn: parent; name: "controls"; font.pixelSize: bar.u * 0.46 }
                onClicked: ShellState.toggleControls()
            }
            // the macOS layout's dock ends with Downloads and the Trash (the live widgets live in the menu bar there)
            BarItem {
                visible: Prefs.mac
                u: bar.u; mouseX: row.mx; magnify: Prefs.dockMagnify; tip: "Downloads"
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3 * bar.s; radius: width * 0.24
                    gradient: Gradient { GradientStop { position: 0; color: "#6ec6ff" } GradientStop { position: 1; color: "#2a8be0" } }
                    Glyph { anchors.centerIn: parent; name: "downloads"; font.pixelSize: parent.width * 0.55; color: "white" }
                }
                // xdg-user-dir answers $HOME when no Downloads folder is set up, and xdg-open had no app for folders
                onClicked: ShellState.run("d=$(xdg-user-dir DOWNLOAD 2>/dev/null); [ -n \"$d\" ] && [ \"$d\" != \"$HOME\" ] || d=$HOME/Downloads; mkdir -p \"$d\"; nautilus --new-window \"$d\" >>\"$HOME/.cache/widgdows-dock.log\" 2>&1")
            }
            BarItem {
                visible: Prefs.mac
                u: bar.u; mouseX: row.mx; magnify: Prefs.dockMagnify; tip: Sys.trash > 0 ? "Trash (" + Sys.trash + ")" : "Trash"
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3 * bar.s; radius: width * 0.24
                    color: Qt.rgba(1, 1, 1, 0.16); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                    Glyph { anchors.centerIn: parent; name: Sys.trash > 0 ? "trash" : "trashO"; font.pixelSize: parent.width * 0.58 }
                }
                onClicked: ShellState.run("nautilus --new-window trash:/// >>\"$HOME/.cache/widgdows-dock.log\" 2>&1")
            }
        }
    }
}
