import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Grove: the app launcher (Super key). Search, pinned apps, app folders and everything A-Z.
PanelWindow {
    id: win
    visible: ShellState.groveOpen || panel.opacity > 0
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-grove"
    WlrLayershell.keyboardFocus: ShellState.groveOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    readonly property var apps: (DesktopEntries.applications ? DesktopEntries.applications.values : [])
        .filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    property string view: "home"          // home | all | folder name
    property bool powerOpen: false
    property int sel: 0
    readonly property string q: search.text
    readonly property var found: Find.search(q, apps)
    readonly property var calc: Find.calc(q)
    readonly property var timer: Find.timer(q)
    // the result list: special rows first, then apps, then "search the web"
    readonly property var rows: {
        if (!q.trim()) return [];
        const r = [];
        if (calc !== null) r.push({ kind: "calc", title: String(calc), sub: q + " =" });
        if (timer !== null) r.push({ kind: "timer", title: "Start a " + Timers.fmt(Math.round(timer * 60)) + " timer", sub: "Shows in the Pulse Island" });
        for (const e of found) r.push({ kind: "app", e: e, title: e.name, sub: e.genericName || e.comment || "" });
        r.push({ kind: "web", title: "Search the web for “" + q + "”", sub: "Firefox" });
        return r;
    }
    function menuFor(entry, item, x, y) {
        const wins = Hypr.windows.filter(t => Hypr.entry(t) === entry);
        ShellState.showAppMenu(entry, wins, item, x, y, win.screen, 0);
    }
    function act(row) {
        if (!row) return;
        if (row.kind === "app") ShellState.launch(row.e);
        else if (row.kind === "calc") { Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy", "sh", row.title]); ShellState.closeAll() }
        else if (row.kind === "timer") { Timers.start(timer); ShellState.closeAll() }
        else if (row.kind === "web") ShellState.run("xdg-open 'https://duckduckgo.com/?q=" + encodeURIComponent(q).replace(/'/g, "%27") + "'");
    }
    Connections {
        target: ShellState
        function onGroveOpenChanged() { if (ShellState.groveOpen) { win.powerOpen = false; search.text = ""; win.view = "home"; win.sel = 0; search.forceActiveFocus() } }
    }

    // clicking next to the menu closes it (fully transparent: Hyprland blurs only the menu, not the whole screen)
    MouseArea { anchors.fill: parent; enabled: ShellState.groveOpen; onClicked: ShellState.groveOpen = false }

    Item {
        id: panel
        width: Math.min(780 * win.s, win.width - 40); height: Math.min(700 * win.s, win.height - 130 * win.s)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: (ShellState.groveOpen ? 100 : 60) * win.s
        opacity: ShellState.groveOpen ? 1 : 0
        scale: ShellState.groveOpen ? 1 : 0.94
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        GlassPanel { anchors.fill: parent; radius: 36 * win.s; bezel: 30 * win.s; fill: 0.66; tint: 0.04 }
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 26 * win.s; spacing: 18 * win.s

            // search
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 52 * win.s; radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.10); border.width: 1; border.color: search.activeFocus ? Qt.rgba(1, 1, 1, 0.28) : Theme.line
                Glyph { x: 18 * win.s; anchors.verticalCenter: parent.verticalCenter; name: "search"; font.pixelSize: 22 * win.s; color: Theme.dim }
                TextInput {
                    id: search
                    anchors.fill: parent; anchors.leftMargin: 52 * win.s; anchors.rightMargin: 18 * win.s
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text; font.family: Theme.ui; font.pixelSize: 18 * win.s
                    selectionColor: Theme.accent; clip: true
                    onTextChanged: win.sel = 0
                    Keys.onEscapePressed: { if (win.powerOpen) win.powerOpen = false; else if (text) text = ""; else if (win.view !== "home") win.view = "home"; else ShellState.groveOpen = false }
                    Keys.onDownPressed: win.sel = Math.min(win.sel + 1, Math.max(0, win.rows.length - 1))
                    Keys.onUpPressed: win.sel = Math.max(0, win.sel - 1)
                    Keys.onReturnPressed: win.act(win.rows[win.sel])
                    Keys.onEnterPressed: win.act(win.rows[win.sel])
                    Text { visible: !search.text; anchors.verticalCenter: parent.verticalCenter; text: "Search apps, do sums, “timer 5”…"; color: Theme.dim; font: search.font }
                }
            }

            // results
            ListView {
                id: results
                visible: win.q.trim() !== ""
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 4 * win.s
                model: win.rows
                currentIndex: win.sel
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: results.width; height: 58 * win.s; radius: 16 * win.s
                    color: index === win.sel ? Theme.accent : (rh.hovered ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14 * win.s; anchors.rightMargin: 14 * win.s; spacing: 14 * win.s
                        Item {
                            Layout.preferredWidth: 36 * win.s; Layout.preferredHeight: 36 * win.s
                            IconImage { anchors.fill: parent; visible: modelData.kind === "app"; source: modelData.kind === "app" ? Quickshell.iconPath(modelData.e.icon, "application-x-executable") : "" }
                            Glyph { anchors.centerIn: parent; visible: modelData.kind !== "app"; font.pixelSize: 26 * win.s; name: ({ calc: "calc", timer: "timer", web: "web" })[modelData.kind] || "apps" }
                        }
                        Column {
                            Layout.fillWidth: true
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 16 * win.s; font.weight: Font.DemiBold }
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.sub; visible: text !== ""; color: index === win.sel ? Qt.rgba(1, 1, 1, 0.8) : Theme.dim; font.family: Theme.ui; font.pixelSize: 13 * win.s }
                        }
                        Text { visible: index === win.sel; text: modelData.kind === "calc" ? "Enter to copy" : "Enter"; color: Qt.rgba(1, 1, 1, 0.8); font.family: Theme.ui; font.pixelSize: 12 * win.s }
                    }
                    HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: win.act(modelData) }
                    TapHandler { acceptedButtons: Qt.RightButton; onTapped: (p, button) => { if (modelData.kind === "app") win.menuFor(modelData.e, parent, p.position.x, p.position.y) } }
                }
            }

            // home: pinned + folders. It scrolls when it doesn't fit, so the bottom row always stays inside the menu
            Flickable {
                visible: win.q.trim() === "" && win.view === "home"
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; contentHeight: homeCol.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            ColumnLayout {
                id: homeCol
                width: parent.width; spacing: 12 * win.s
                RowLayout {
                    Text { text: "Pinned"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 16 * win.s; font.weight: Font.Bold }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: allLbl.implicitWidth + 26 * win.s; implicitHeight: 30 * win.s; radius: height / 2; color: Qt.rgba(1, 1, 1, ah.hovered ? 0.16 : 0.09)
                        Text { id: allLbl; anchors.centerIn: parent; text: "All apps  ›"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s }
                        HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: win.view = "all" }
                    }
                }
                Flow {
                    Layout.fillWidth: true; spacing: 4 * win.s
                    Repeater {
                        model: (win.apps, Prefs.startPinned.map(id => DesktopEntries.byId(id)).filter(e => !!e).slice(0, 14))   // win.apps: again once the app list has loaded
                        AppTile { id: pt; required property var modelData; entry: modelData; s: win.s; onLaunched: ShellState.launch(modelData); onMenu: (x, y) => win.menuFor(modelData, pt, x, y) }
                    }
                }
                Text { text: "Folders"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 16 * win.s; font.weight: Font.Bold; topPadding: 6 * win.s }
                GridLayout {
                    Layout.fillWidth: true; columns: 5; rowSpacing: 14 * win.s; columnSpacing: 10 * win.s
                    Repeater {
                        model: Find.folders
                        Item {
                            id: fold
                            required property var modelData
                            readonly property var inside: win.apps.filter(e => Find.folderOf(e) === modelData.name)
                            visible: inside.length > 0
                            Layout.fillWidth: true; implicitHeight: 140 * win.s
                            Rectangle {
                                id: box
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 104 * win.s; height: width; radius: 26 * win.s
                                color: Qt.rgba(1, 1, 1, fh.hovered ? 0.16 : 0.10); border.width: 1; border.color: Theme.line
                                scale: ft.pressed ? 0.94 : 1
                                Behavior on scale { NumberAnimation { duration: 100 } }
                                Grid {
                                    anchors.centerIn: parent; columns: 2; spacing: 10 * win.s
                                    Repeater {
                                        model: fold.inside.slice(0, 4)
                                        IconImage { required property var modelData; width: 38 * win.s; height: width; asynchronous: true; source: Quickshell.iconPath(modelData.icon, "application-x-executable") }
                                    }
                                }
                            }
                            Text { anchors.top: box.bottom; anchors.topMargin: 8 * win.s; anchors.horizontalCenter: parent.horizontalCenter; text: fold.modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s }
                            HoverHandler { id: fh; cursorShape: Qt.PointingHandCursor }
                            TapHandler { id: ft; onTapped: win.view = fold.modelData.name }
                        }
                    }
                }
            }
            }

            // a folder, or all apps
            ColumnLayout {
                visible: win.q.trim() === "" && win.view !== "home"
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10 * win.s
                RowLayout {
                    Glyph { name: "back"; font.pixelSize: 22 * win.s; TapHandler { onTapped: win.view = "home" } HoverHandler { cursorShape: Qt.PointingHandCursor } }
                    Text { text: win.view === "all" ? "All apps" : win.view; color: Theme.text; font.family: Theme.ui; font.pixelSize: 18 * win.s; font.weight: Font.Bold }
                }
                GridView {
                    id: grid
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    cellWidth: width / 6; cellHeight: 112 * win.s
                    model: win.view === "all" ? win.apps : win.apps.filter(e => Find.folderOf(e) === win.view)
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    delegate: Item {
                        required property var modelData
                        width: grid.cellWidth; height: grid.cellHeight
                        AppTile { id: gt; anchors.centerIn: parent; entry: modelData; s: win.s; onLaunched: ShellState.launch(modelData); onMenu: (x, y) => win.menuFor(modelData, gt, x, y) }
                    }
                }
            }

            // bottom row, like the Windows start menu: you on the left, the power button on the right
            RowLayout {
                Layout.fillWidth: true; spacing: 10 * win.s
                Rectangle {
                    implicitWidth: 34 * win.s; implicitHeight: 34 * win.s; radius: height / 2
                    gradient: Gradient { GradientStop { position: 0; color: "#a0a0a8" } GradientStop { position: 1; color: "#6e6e76" } }
                    Text { anchors.centerIn: parent; text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase(); color: "white"; font.family: Theme.ui; font.pixelSize: 15 * win.s; font.weight: Font.DemiBold }
                }
                Text { text: Quickshell.env("USER") || ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s }
                Item { Layout.fillWidth: true }
                Repeater {   // settings, then power
                    model: [["cog", "Settings", () => ShellState.openSettings("general")], ["power", "Power", () => win.powerOpen = !win.powerOpen]]
                    Rectangle {
                        required property var modelData
                        implicitWidth: 40 * win.s; implicitHeight: 40 * win.s; radius: height / 2
                        color: Qt.rgba(1, 1, 1, bh.hovered || (modelData[0] === "power" && win.powerOpen) ? 0.18 : 0.08)
                        Glyph { anchors.centerIn: parent; name: modelData[0]; font.pixelSize: 20 * win.s }
                        HoverHandler { id: bh; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: modelData[2]() }
                    }
                }
            }
        }

        // the power menu, above the power button
        Rectangle {
            visible: win.powerOpen
            anchors.right: parent.right; anchors.rightMargin: 20 * win.s
            anchors.bottom: parent.bottom; anchors.bottomMargin: 74 * win.s
            width: 200 * win.s; height: pcol.implicitHeight + 12 * win.s; radius: 12 * win.s
            color: Qt.rgba(0.14, 0.14, 0.15, 0.97); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
            Column {
                id: pcol; anchors.centerIn: parent; width: parent.width - 12 * win.s
                Repeater {
                    model: [["lock", "Lock", "widgdows-lock"], ["sleepMode", "Sleep", "systemctl suspend"],
                            ["logout", "Sign out", "hyprctl dispatch 'hl.dsp.exit()'"], ["restart", "Restart", "systemctl reboot"], ["power", "Shut down", "systemctl poweroff"]]
                    Rectangle {
                        required property var modelData
                        width: pcol.width; height: 36 * win.s; radius: 7 * win.s
                        color: ph.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter; x: 10 * win.s; spacing: 10 * win.s
                            Glyph { name: modelData[0]; font.pixelSize: 17 * win.s; color: Theme.dim }
                            Text { text: modelData[1]; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s }
                        }
                        HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: { win.powerOpen = false; modelData[2].startsWith("systemctl ") && modelData[2] !== "systemctl suspend" ? ShellState.power(modelData[2].slice(10)) : ShellState.run(modelData[2]) } }
                    }
                }
            }
        }
    }
}
