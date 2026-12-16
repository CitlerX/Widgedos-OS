import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Widgdows Store: find, install and remove apps. The apps come from Flathub (Flatpak), installed for you alone,
// so no password is needed. Opened from Grove ("Widgdows Store") or `qs ... ipc call store open`.
FloatingWindow {
    id: win
    visible: ShellState.storeOpen
    title: "Widgdows Store"
    readonly property var scr: win.screen || (Quickshell.screens.length ? Quickshell.screens[0] : null)
    implicitWidth: scr ? Math.min(980, scr.width - 40) : 980
    implicitHeight: scr ? Math.min(680, scr.height - 140) : 680
    color: "transparent"
    onVisibleChanged: { if (!visible) ShellState.storeOpen = false; else { refresh(); setup.running = true; search.forceActiveFocus() } }

    // a handful of popular apps for the front page (Flathub ids)
    readonly property var featured: [
        ["com.discordapp.Discord", "Discord", "Talk, video chat and hang out with friends"],
        ["com.spotify.Client", "Spotify", "Music and podcasts"],
        ["com.valvesoftware.Steam", "Steam", "Games and the Steam store"],
        ["org.prismlauncher.PrismLauncher", "Prism Launcher", "Minecraft, with mods"],
        ["com.heroicgameslauncher.hgl", "Heroic", "Epic, GOG and Amazon games"],
        ["com.google.Chrome", "Google Chrome", "Web browser"],
        ["com.brave.Browser", "Brave", "Private web browser"],
        ["com.visualstudio.code", "Visual Studio Code", "Code editor"],
        ["com.obsproject.Studio", "OBS Studio", "Record and stream your screen"],
        ["org.videolan.VLC", "VLC", "Plays every video and music file"],
        ["org.gimp.GIMP", "GIMP", "Edit photos and pictures"],
        ["org.kde.krita", "Krita", "Digital painting"],
        ["org.blender.Blender", "Blender", "3D modelling and animation"],
        ["org.kde.kdenlive", "Kdenlive", "Video editor"],
        ["org.libreoffice.LibreOffice", "LibreOffice", "Documents, spreadsheets and presentations"],
        ["org.telegram.desktop", "Telegram", "Messages"],
        ["org.signal.Signal", "Signal", "Private messages"],
        ["us.zoom.Zoom", "Zoom", "Video meetings"],
        ["org.mozilla.Thunderbird", "Thunderbird", "Email"],
        ["com.usebottles.bottles", "Bottles", "Run Windows programs"]
    ].map(a => ({ id: a[0], name: a[1], desc: a[2] }))

    property var installed: []        // app ids
    property var results: []          // search results
    property var busy: ({})           // id -> "Installing…" / "Removing…"
    property string status: ""
    readonly property var shown: search.text.trim() ? results : featured
    function iconOf(id) { return "https://dl.flathub.org/repo/appstream/x86_64/icons/128x128/" + id + ".png" }

    function refresh() { list.running = false; list.running = true }   // restart: a run already going may predate the change
    Process {   // what is installed (for you and for everyone)
        id: list
        command: ["sh", "-c", "flatpak list --app --columns=application 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: win.installed = text.split("\n").map(x => x.trim()).filter(x => x) }
    }
    Process {   // Flathub, for you alone, the first time
        id: setup
        onExited: if (search.text.trim()) searchLater.restart()
        // (and its app list, which search reads; runs again each time the store opens)
        command: ["sh", "-c", "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; flatpak update --user --appstream flathub >/dev/null 2>&1"]
    }
    Timer { id: searchLater; interval: 450; onTriggered: if (search.text.trim()) { finder.running = false; finder.running = true } }
    Process {
        id: finder
        command: ["flatpak", "search", "--columns=application,name,description,remotes", "--", search.text.trim()]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!search.text.trim()) return;   // cleared while searching: the front page shows
                const out = [];
                for (const l of text.split("\n")) {
                    const p = l.split("\t"); if (p.length < 2 || !/\./.test(p[0]) || out.some(o => o.id === p[0])) continue;
                    if (p.length > 3 && p[3].split(",").map(x => x.trim()).indexOf("flathub") < 0) continue;   // Get installs from Flathub
                    out.push({ id: p[0].trim(), name: (p[1] || p[0]).trim(), desc: (p[2] || "").trim() });
                }
                win.results = out.slice(0, 60);
                win.status = out.length ? "" : "Nothing found for “" + search.text.trim() + "”.";
            }
        }
    }
    // install or remove: each in its own process (flatpak's own lock makes them wait for each other)
    Component {
        id: job
        Process {
            property string app: ""
            property string what: ""
            onExited: (code) => {
                const b = Object.assign({}, win.busy); delete b[app]; win.busy = b;
                if (code !== 0) win.status = what === "install" ? "Could not install it (no internet?). Try again." : "Could not remove it. Try again.";
                win.refresh(); destroy();
            }
        }
    }
    function act(id, what) {
        if (busy[id]) return;
        const b = Object.assign({}, busy); b[id] = what === "install" ? "Installing…" : "Removing…"; busy = b; status = "";
        // install adds the remote first (Get may come before setup is done); remove: ours are --user, preinstalled ones system-wide
        const cmd = what === "install" ? ["sh", "-c", "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; flatpak install --user -y --noninteractive flathub \"$1\"", "sh", id] : ["sh", "-c", "(flatpak uninstall --user -y --noninteractive \"$1\" || flatpak uninstall --system -y --noninteractive \"$1\") && flatpak uninstall --user --unused -y --noninteractive", "sh", id];
        job.createObject(win, { app: id, what: what, command: cmd, running: true });
    }

    Shortcut { sequences: ["Escape", "Ctrl+W"]; onActivated: ShellState.storeOpen = false }
    Rectangle {
        anchors.fill: parent; radius: 12
        color: Qt.rgba(0.11, 0.11, 0.12, Prefs.liquidGlass ? 0.5 : 0.97); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.10)
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 20; spacing: 14
        RowLayout {
            spacing: 12
            Glyph { name: "store"; font.pixelSize: 26; color: Theme.accent }
            Text { text: "Widgdows Store"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 20; font.weight: Font.Bold }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 320; implicitHeight: 34; radius: 17; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Theme.line
                Glyph { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "search"; font.pixelSize: 16; color: Theme.dim }
                TextInput {
                    id: search
                    anchors.fill: parent; anchors.leftMargin: 34; anchors.rightMargin: 12; verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text; font.family: Theme.ui; font.pixelSize: 14; clip: true; selectionColor: Theme.accent
                    onTextChanged: { win.status = ""; searchLater.restart() }
                    Text { visible: !search.text; anchors.verticalCenter: parent.verticalCenter; text: "Search apps and games"; color: Theme.dim; font: search.font }
                }
            }
            Glyph {   // close
                name: "close"; font.pixelSize: 20; color: Theme.dim
                TapHandler { onTapped: ShellState.storeOpen = false }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
        Text {
            text: win.status || (search.text.trim() ? (finder.running ? "Searching…" : "") : "Popular apps")
            visible: text !== ""; color: win.status ? Theme.dim : Theme.text; font.family: Theme.ui; font.pixelSize: 15; font.weight: win.status ? Font.Normal : Font.Bold
        }
        GridView {
            id: grid
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: width / Math.max(1, Math.floor(width / 300)); cellHeight: 96
            model: win.shown
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: Item {
                required property var modelData
                readonly property bool have: win.installed.indexOf(modelData.id) >= 0
                // preinstalled as a system app (Discord, Steam, Spotify): open that one instead of offering Get
                readonly property var sysApp: have ? null : (DesktopEntries.applications.values.find(e => e.name.toLowerCase().startsWith(modelData.name.toLowerCase())) || null)
                readonly property string doing: win.busy[modelData.id] || ""
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 5; radius: 12; color: Qt.rgba(1, 1, 1, ch.hovered ? 0.08 : 0.05)
                    HoverHandler { id: ch }
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 12; spacing: 12
                        Item {
                            Layout.preferredWidth: 52; Layout.preferredHeight: 52
                            Image { id: ic; anchors.fill: parent; source: win.iconOf(modelData.id); sourceSize.width: 104; asynchronous: true; fillMode: Image.PreserveAspectFit }
                            Glyph { anchors.centerIn: parent; visible: ic.status !== Image.Ready; name: "apps"; font.pixelSize: 34; color: Theme.dim }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14; font.weight: Font.DemiBold }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap; text: modelData.desc; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 }
                        }
                        ColumnLayout {
                            spacing: 4
                            MacButton {
                                text: doing || (have || sysApp ? "Open" : "Get"); primary: !have && !sysApp && !doing
                                // the Store closes on Open: it floats, so the app would open behind it
                                onClicked: if (!doing) {
                                    if (sysApp) { ShellState.storeOpen = false; sysApp.execute() }
                                    else if (have) { ShellState.storeOpen = false; Quickshell.execDetached(["flatpak", "run", modelData.id]) }
                                    else win.act(modelData.id, "install")
                                }
                            }
                            Text {
                                visible: have && !doing; Layout.alignment: Qt.AlignHCenter
                                text: "Remove"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11
                                TapHandler { onTapped: win.act(modelData.id, "remove") }
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                            }
                        }
                    }
                }
            }
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: "Apps come from Flathub. Installing can take a few minutes the first time."
            color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11
        }
    }
}
