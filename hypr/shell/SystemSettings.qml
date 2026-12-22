import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Hyprland

// System Settings, laid out like macOS: traffic lights, a sidebar with coloured icons, inset groups on the right
FloatingWindow {
    id: win
    visible: ShellState.settingsOpen
    title: "System Settings"
    // fits the screen (with room for the PulseBar), so the traffic lights can always be reached
    readonly property var scr: win.screen || (Quickshell.screens.length ? Quickshell.screens[0] : null)
    implicitWidth: scr ? Math.min(940, scr.width - 40) : 940
    implicitHeight: scr ? Math.min(660, scr.height - 140) : 660
    minimumSize: Qt.size(Math.min(780, implicitWidth), Math.min(520, implicitHeight))
    color: "transparent"
    onVisibleChanged: if (!visible) ShellState.settingsOpen = false

    readonly property var panes: [
        { id: "wifi", name: "Wi-Fi", icon: "wifi", tone: "#0a84ff", group: 0 },
        { id: "bluetooth", name: "Bluetooth", icon: "bluetooth", tone: "#0a84ff", group: 0 },
        { id: "notifications", name: "Notifications", icon: "bell", tone: "#ff3b30", group: 1 },
        { id: "sound", name: "Sound", icon: "speaker", tone: "#ff2d55", group: 1 },
        { id: "focus", name: "Focus", icon: "moon", tone: "#5e5ce6", group: 1 },
        { id: "general", name: "General", icon: "cog", tone: "#8e8e93", group: 2 },
        { id: "appearance", name: "Appearance", icon: "darkMode", tone: "#3a3a3c", group: 2 },
        { id: "desktop", name: "Desktop & PulseBar", icon: "dock", tone: "#3a3a3c", group: 2 },
        { id: "displays", name: "Displays", icon: "monitor", tone: "#0a84ff", group: 2 },
        { id: "wallpaper", name: "Wallpaper", icon: "image", tone: "#32ade6", group: 2 },
        { id: "battery", name: "Battery", icon: "battery", tone: "#30d158", group: 3 },
        { id: "keyboard", name: "Keyboard", icon: "keyboard", tone: "#8e8e93", group: 3 },
        { id: "update", name: "Software Update", icon: "update", tone: "#8e8e93", group: 3 }
    ]
    property string filter: ""
    readonly property var shown: panes.filter(p => !filter || p.name.toLowerCase().indexOf(filter.toLowerCase()) >= 0)
    readonly property var pane: panes.find(p => p.id === ShellState.settingsPane) || panes[5]

    // facts for General > About
    property var about: ({})
    Process {
        id: aboutProc
        running: win.visible
        command: ["sh", "-c", ". /etc/os-release; echo \"os=$PRETTY_NAME\"; echo \"host=$(cat /etc/hostname 2>/dev/null)\"; echo \"kernel=$(uname -r)\"; " +
            "echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')\"; " +
            "echo \"gpu=$(lspci 2>/dev/null | grep -Ei 'vga|3d' | head -n1 | cut -d: -f3 | sed 's/^ //')\"; " +
            "echo \"ram=$(awk '/MemTotal/ {printf \"%.0f GB\", $2/1048576}' /proc/meminfo)\"; " +
            "echo \"disk=$(df -h / | awk 'NR==2 {print $4\" free of \"$2}')\"; echo \"user=$(id -un)\"; echo \"name=$(getent passwd $(id -un) | cut -d: -f5 | cut -d, -f1)\"; " +
            "echo \"tz=$(timedatectl show -p Timezone --value 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {};
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1).trim() }
                win.about = Object.assign({}, win.about, o);
            }
        }
        onStarted: updCount.running = true
    }
    // Software Update: runs in a terminal in its own session (setsid), so nothing that happens to the shell can stop
    // pacman half-way; when the desktop package changed, the shell restarts once the window is closed.
    // When it closes, count again (it still said "2 updates" afterwards)
    Process {
        id: updRun
        command: ["setsid", "-w", "kitty", "--title", "Software Update", "sh", "-c",
            "v=$(pacman -Q widgdows-shell 2>/dev/null); sudo pacman -Syu; flatpak update -y 2>/dev/null; echo; " +
            "if [ \"$(pacman -Q widgdows-shell 2>/dev/null)\" != \"$v\" ]; then echo 'Done. The desktop restarts when you press Enter.'; read _; pkill -x qs; " +
            "else echo 'Done. Press Enter to close.'; read _; fi"]
        onExited: updCount.running = true
    }
    Process {
        id: updCount
        // checkupdates: 0 = there are some, 2 = none, anything else = it could not check
        command: ["sh", "-c", "u=$(checkupdates 2>/dev/null); r=$?; [ $r = 0 ] || [ $r = 2 ] || { echo '?'; exit; }; " +
            "echo $(( $(printf %s \"$u\" | grep -c .) + $(flatpak remote-ls --updates 2>/dev/null | grep -c .) ))"]
        stdout: StdioCollector { onStreamFinished: win.about = Object.assign({}, win.about, { updates: text.trim() }) }
    }
    readonly property string updText: about.updates === undefined ? "Checking for updates…" : about.updates === "?" ? "Could not check for updates (no internet?)" : about.updates > 0 ? about.updates + " updates available" : ""
    readonly property string userName: about.name || about.user || "You"

    // time zones for General > Time zone
    property var zones: []
    Process {
        running: win.visible && win.zones.length === 0
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: win.zones = text.split("\n").filter(x => x) }
    }
    function setZone(z) {
        // sudo -n works in the live system (no password there); otherwise timedatectl asks for the password itself
        tzSet.command = ["sh", "-c", "sudo -n timedatectl set-timezone \"$1\" 2>/dev/null || timedatectl set-timezone \"$1\"", "sh", z];
        tzSet.running = false; tzSet.running = true;   // a newer pick replaces one still being applied
        win.about = Object.assign({}, win.about, { tz: z });
        win.tzFailed = false;
    }
    property bool tzFailed: false
    Process {
        id: tzSet
        onExited: code => {
            if (code !== 0 && !tzSet.running) win.tzFailed = true;   // a newer pick that replaced this one doesn't count
            tzRead.running = true;   // show the zone that is really set, whether or not it changed
        }
    }
    Process {
        id: tzRead
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        stdout: StdioCollector { onStreamFinished: { if (text.trim()) win.about = Object.assign({}, win.about, { tz: text.trim() }); Date.timeZoneUpdated() } }
    }

    component Label: Text { color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 }
    component Dim: Text { color: Theme.dim; font.family: Theme.ui; font.pixelSize: 13 }

    Shortcut { sequences: ["Escape", "Ctrl+W"]; onActivated: ShellState.settingsOpen = false }
    Rectangle {   // window background (Hyprland blurs what shows through the sidebar)
        anchors.fill: parent; radius: 12
        color: Qt.rgba(0.11, 0.11, 0.12, Prefs.liquidGlass ? 0.5 : 0.97)   // Liquid Glass: Hyprland frosts what shows through
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.10)
    }
    RowLayout {
        anchors.fill: parent; spacing: 0

        // ── sidebar ──
        Rectangle {
            Layout.preferredWidth: 240; Layout.fillHeight: true
            color: Qt.rgba(0.17, 0.17, 0.18, 0.80); radius: 12
            Rectangle { anchors.right: parent.right; width: 12; height: parent.height; color: parent.color }
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.rgba(0, 0, 0, 0.5) }
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 8
                Row {   // traffic lights
                    spacing: 8; leftPadding: 6; topPadding: 6; bottomPadding: 10
                    Repeater {
                        model: [["#ff5f57", "close"], ["#febc2e", "minus"], ["#28c840", "plus"]]
                        Rectangle {
                            required property var modelData
                            required property int index
                            width: 12; height: 12; radius: 6; color: modelData[0]
                            border.width: 0.5; border.color: Qt.rgba(0, 0, 0, 0.25)
                            Glyph { anchors.centerIn: parent; visible: lights.hovered; name: modelData[1]; font.pixelSize: 9; color: Qt.rgba(0, 0, 0, 0.6) }
                            TapHandler {
                                onTapped: {
                                    if (index === 2) Hypr.run("hl.dsp.window.fullscreen()");   // green: full screen, like macOS
                                    else ShellState.settingsOpen = false;
                                }
                            }
                        }
                    }
                    HoverHandler { id: lights }
                }
                Rectangle {   // search
                    Layout.fillWidth: true; implicitHeight: 30; radius: 8; color: Qt.rgba(1, 1, 1, 0.08)
                    Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "search"; font.pixelSize: 15; color: Theme.dim }
                    TextInput {
                        id: find
                        anchors.fill: parent; anchors.leftMargin: 30; anchors.rightMargin: 8; verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text; font.family: Theme.ui; font.pixelSize: 13; clip: true; selectionColor: Theme.accent
                        onTextChanged: win.filter = text
                        Dim { visible: !find.text; anchors.verticalCenter: parent.verticalCenter; text: "Search" }
                    }
                }
                Rectangle {   // account
                    Layout.fillWidth: true; implicitHeight: 58; radius: 10
                    color: acc.hovered ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
                            gradient: Gradient { GradientStop { position: 0; color: "#a0a0a8" } GradientStop { position: 1; color: "#6e6e76" } }
                            Text { anchors.centerIn: parent; text: win.userName.charAt(0).toUpperCase(); color: "white"; font.family: Theme.ui; font.pixelSize: 18; font.weight: Font.DemiBold }
                        }
                        Column {
                            Layout.fillWidth: true
                            Label { text: win.userName; font.weight: Font.DemiBold; elide: Text.ElideRight; width: parent.width }
                            Dim { text: "Widgdows account"; font.pixelSize: 12 }
                        }
                    }
                    HoverHandler { id: acc }
                }
                ListView {
                    id: side
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 1
                    model: win.shown
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property bool gap: index > 0 && win.shown[index - 1].group !== modelData.group
                        width: side.width; height: 30 + (gap ? 12 : 0)
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; height: 30; radius: 7
                            color: ShellState.settingsPane === modelData.id ? Theme.accent : (sh.hovered ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 6; spacing: 8
                                MacIcon { icon: modelData.icon; tone: modelData.tone; size: 22 }
                                Label { Layout.fillWidth: true; text: modelData.name; font.pixelSize: 13; elide: Text.ElideRight }
                            }
                            HoverHandler { id: sh }
                            TapHandler { onTapped: ShellState.settingsPane = modelData.id }
                        }
                    }
                }
            }
        }

        // ── the pane ──
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0
            RowLayout {   // title bar
                Layout.fillWidth: true; Layout.preferredHeight: 52; Layout.leftMargin: 18; spacing: 10
                Glyph { name: "chevronL"; font.pixelSize: 20; color: Theme.dim }
                Glyph { name: "chevronR"; font.pixelSize: 20; color: Qt.rgba(1, 1, 1, 0.25) }
                Label { text: win.pane.name; font.pixelSize: 15; font.weight: Font.Bold }
                Item { Layout.fillWidth: true }
            }
            Loader {
                Layout.fillWidth: true; Layout.fillHeight: true
                sourceComponent: ({
                    wifi: wifiPane, bluetooth: btPane, notifications: notePane, sound: soundPane, focus: focusPane,
                    general: generalPane, appearance: lookPane, desktop: deskPane, displays: displayPane,
                    wallpaper: wallPane, battery: batteryPane, keyboard: keysPane, update: updatePane
                })[win.pane.id] || generalPane
            }
        }
    }

    // ───────── panes ─────────
    Component {
        id: generalPane
        MacPane {
            icon: "cog"; tone: "#8e8e93"; title: "General"; description: "Manage your computer: see what's inside, update it and set the date and time."
            MacGroup {
                title: "About"
                MacRow { title: "Name"; Dim { text: win.about.host || "widgdows" } }
                MacRow { title: "System"; Dim { text: win.about.os || "Widgdows OS" } }
                MacRow { title: "Processor"; Dim { text: win.about.cpu || "…"; width: 380; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft } }
                MacRow { title: "Graphics"; Dim { text: win.about.gpu || "…"; width: 380; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft } }
                MacRow { title: "Memory"; Dim { text: win.about.ram || "…" } }
                MacRow { title: "Storage"; Dim { text: win.about.disk || "…" } }
                MacRow { title: "Kernel"; divider: false; Dim { text: win.about.kernel || "…" } }
            }
            MacGroup {
                MacRow { icon: "update"; tone: "#8e8e93"; title: "Software Update"; subtitle: win.updText || "Widgdows OS is up to date"; clickable: true; onClicked: ShellState.settingsPane = "update"; Glyph { name: "chevronR"; color: Theme.dim; font.pixelSize: 16 } }
                MacRow { icon: "clockO"; tone: "#8e8e93"; title: "24-hour time"; MacSwitch { checked: Prefs.clock24; onToggled: v => Prefs.clock24 = v } }
                MacRow {
                    icon: "web"; tone: "#0a84ff"; title: "Time zone"; subtitle: win.tzFailed ? "Could not change the time zone (permission was refused)" : "The clock follows it (the time itself comes from the internet)"; divider: false
                    ComboBox {
                        width: 260; model: win.zones
                        currentIndex: win.zones.indexOf(win.about.tz || "")
                        onActivated: i => win.setZone(win.zones[i])
                    }
                }
            }
        }
    }
    Component {
        id: updatePane
        MacPane {
            icon: "update"; tone: "#8e8e93"; title: "Software Update"
            description: "Updates bring new widgets, fixes and apps. Widgdows OS updates come with the rest of the system."
            MacGroup {
                MacRow {
                    title: win.updText || "Your system is up to date"
                    subtitle: "System, apps and Flatpak apps"; divider: false
                    MacButton { text: "Update Now"; primary: true; onClicked: updRun.running = true }
                }
            }
        }
    }
    Component {
        id: lookPane
        MacPane {
            icon: "darkMode"; tone: "#3a3a3c"; title: "Appearance"; description: "Colours, light or dark apps and how see-through the glass is."
            MacGroup {
                MacRow {
                    title: "Apps"
                    MacSegmented {
                        options: ["Light", "Dark"]; current: Prefs.darkMode ? 1 : 0
                        onPicked: i => ShellState.setDark(i === 1)
                    }
                }
                MacRow {
                    title: "Colour theme"; subtitle: "The tint of the dock, menu bar, menus and panels"
                    MacSegmented {
                        options: ["Grey", "Burgundy", "True Black"]
                        current: ["grey", "burgundy", "black"].indexOf(Prefs.theme)
                        onPicked: i => { const t = ["grey", "burgundy", "black"][i]; Prefs.theme = t; Prefs.accent = Theme.themes[t][2] }
                    }
                }
                MacRow {
                    title: "Accent colour"
                    Row {
                        spacing: 9
                        Repeater {
                            model: ["#0a84ff", "#bf5af2", "#ff375f", "#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#8e8e93"]
                            Rectangle {
                                required property string modelData
                                width: 18; height: 18; radius: 9; color: modelData
                                border.width: Prefs.accent === modelData ? 2 : 0; border.color: "white"
                                TapHandler { onTapped: Prefs.accent = modelData }
                            }
                        }
                    }
                }
                MacRow {
                    title: "Liquid Glass everywhere"; subtitle: "App windows turn to frosted glass too, not only the dock and menus"
                    MacSwitch {
                        checked: Prefs.liquidGlass
                        // Hyprland reads the setting from settings.json when it reloads its config
                        onToggled: v => {
                            Prefs.liquidGlass = v; if (v) Prefs.reduceTransparency = false;
                            Quickshell.execDetached(["sh", "-c", "widgdows-glass " + (v ? "on" : "off") + "; sleep 1; hyprctl reload"]);
                        }
                    }
                }
                MacRow { title: "Reduce transparency"; MacSwitch { checked: Prefs.reduceTransparency; onToggled: v => Prefs.reduceTransparency = v } }
                MacRow { title: "App theme and icons"; subtitle: "GTK theme, icons, cursor and fonts"; divider: false; MacButton { text: "Open…"; onClicked: ShellState.run("nwg-look") } }
            }
        }
    }
    Component {
        id: deskPane
        MacPane {
            icon: "dock"; tone: "#3a3a3c"; title: "Desktop & PulseBar"; description: "The bar at the bottom, the Pulse Island at the top and the widgets on your desktop."
            MacGroup {
                title: "Layout"
                footer: "Orchard: PulseBar with live widgets and the Pulse Island. macOS: a menu bar with the island as its notch, a classic dock and small widgets in the corner. Switching also lays out the widgets for that style."
                MacRow {
                    title: "Desktop layout"; divider: false
                    MacSegmented { options: ["Orchard", "macOS"]; current: Prefs.mac ? 1 : 0; onPicked: i => { const n = i === 1 ? "mac" : "orchard"; if (Prefs.layout !== n) { Prefs.layout = n; Widgets.usePreset(n); Prefs.reloadHypr() } } }
                }
            }
            MacGroup {
                title: "PulseBar"
                MacRow { title: "Size"; MacSlider { implicitWidth: 240; value: (Prefs.dockScale - 0.7) / 0.7; onMoved: v => Prefs.dockScale = 0.7 + v * 0.7 } }
                MacRow { title: "Magnification"; MacSwitch { checked: Prefs.dockMagnify; onToggled: v => Prefs.dockMagnify = v } }
                MacRow { title: "Automatically hide and show the PulseBar"; MacSwitch { checked: Prefs.barAutoHide; onToggled: v => Prefs.barAutoHide = v } }
                MacRow { title: "Pinned apps"; subtitle: "Right-click an app in the PulseBar or in Grove and choose Pin to taskbar"; divider: false; Dim { text: Prefs.pinned.filter(id => !!DesktopEntries.byId(id)).length + " apps" } }
            }
            MacGroup {
                title: "Pulse Island"
                MacRow { title: "Hot corner"; subtitle: "Push the pointer into the top-left corner to open Overview"; MacSwitch { checked: Prefs.hotCorner; onToggled: v => Prefs.hotCorner = v } }
                MacRow { title: "Menu bar"; subtitle: "The bar at the top with menus, status and the clock (always on in the macOS layout)"; MacSwitch { checked: Prefs.showMenuBar; enabled: !Prefs.mac; onToggled: v => Prefs.menuBar = v } }
                MacRow { title: "Notch"; subtitle: "Move the pointer to the top of the screen and the island docks there as a notch"; MacSwitch { checked: Prefs.notch; onToggled: v => Prefs.notch = v } }
                MacRow { title: "Keep windows clear of the island"; divider: false; MacSwitch { checked: Prefs.islandReserve; onToggled: v => Prefs.islandReserve = v } }
            }
            MacGroup {
                title: "Widgets"
                MacRow {
                    title: "Weather location"; subtitle: "Leave empty to use where your internet connection is"
                    Rectangle {
                        width: 200; height: 26; radius: 6; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Theme.line
                        TextInput {
                            id: cityIn
                            anchors.fill: parent; anchors.margins: 5; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13; clip: true
                            text: Prefs.weatherCity; onEditingFinished: Prefs.weatherCity = text.trim()
                            Text { visible: !cityIn.text; text: "Automatic"; color: Theme.dim; font: cityIn.font }
                        }
                    }
                }
                MacRow { title: "Show widgets on the desktop"; MacSwitch { checked: Prefs.showWidgets; onToggled: v => Prefs.showWidgets = v } }
                MacRow { title: "Add, move and remove widgets"; divider: false; MacButton { text: "Edit Widgets…"; onClicked: { ShellState.settingsOpen = false; Widgets.editing = true } } }
            }
        }
    }
    Component {
        id: displayPane
        MacPane {
            icon: "monitor"; tone: "#0a84ff"; title: "Displays"; description: "Resolution, arrangement, brightness and Night Shift."
            MacGroup {
                MacRow { title: "Resolution and arrangement"; MacButton { text: "Arrange…"; onClicked: ShellState.run("nwg-displays") } }
                MacRow {
                    title: "Night Shift"; subtitle: "Warmer colours in the evening"; divider: false
                    MacSwitch {
                        checked: Prefs.nightShift
                        onToggled: v => { Prefs.nightShift = v; Quickshell.execDetached(["sh", "-c", v ? "pkill hyprsunset; hyprsunset -t 4200 >/dev/null 2>&1 &" : "pkill hyprsunset"]) }
                    }
                }
            }
        }
    }
    Component {
        id: wallPane
        MacPane {
            id: wp
            icon: "image"; tone: "#32ade6"; title: "Wallpaper"
            Component.onCompleted: { Walls.refresh(); WallpaperEngine.refresh() }
            readonly property var all: Walls.photos.concat(Walls.mine).map(p => ({ id: p.id, title: p.title, preview: Walls.url(p.path) }))
                .concat([{ id: "widgdows", title: "Widgdows glass", preview: "file:///usr/share/widgdows/wallpapers/widgdows-glass-1920x1080.png" }])
            MacGroup {
                title: "Pictures"
                footer: "Put your own pictures in Pictures/Wallpapers to see them here."
                Flow {
                    // as many 150-px tiles as fit, the leftover space split evenly between them
                    readonly property int cols: Math.max(1, Math.floor((parent.width - 24 + 12) / 162))
                    width: parent.width; padding: 12; spacing: cols > 1 ? Math.min(40, (parent.width - 24 - cols * 150) / (cols - 1)) : 12
                    Repeater {
                        model: wp.all
                        Column {
                            required property var modelData
                            spacing: 4
                            ClippingRectangle {
                                width: 150; height: 94; radius: 9; color: "#333"
                                border.width: Prefs.wallpaper === modelData.id ? 3 : 0; border.color: Theme.accent
                                Image { anchors.fill: parent; source: modelData.preview; fillMode: Image.PreserveAspectCrop; sourceSize.width: 300; asynchronous: true }
                                TapHandler { onTapped: Prefs.wallpaper = modelData.id }
                            }
                            Dim { width: 150; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; text: modelData.title; font.pixelSize: 11 }
                        }
                    }
                }
            }
            MacGroup {
                title: "Wallpaper Engine"
                footer: WallpaperEngine.available ? "Moving wallpapers from your Steam Workshop subscriptions." : "Install Wallpaper Engine for Linux to use them: sudo pacman -S linux-wallpaperengine-v3-bin"
                Flow {
                    visible: WallpaperEngine.items.length > 0
                    width: parent.width; padding: 12; spacing: 12
                    Repeater {
                        model: WallpaperEngine.items
                        Column {
                            required property var modelData
                            spacing: 4
                            ClippingRectangle {
                                width: 150; height: 94; radius: 9; color: "#333"
                                border.width: Prefs.wallpaper === "we:" + modelData.id ? 3 : 0; border.color: Theme.accent
                                AnimatedImage { anchors.fill: parent; source: modelData.preview; fillMode: Image.PreserveAspectCrop; playing: false }
                                TapHandler { onTapped: Prefs.wallpaper = "we:" + modelData.id }
                            }
                            Dim { width: 150; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; text: modelData.title; font.pixelSize: 11 }
                        }
                    }
                }
                MacRow { title: "Frames per second"; MacSegmented { options: ["15", "30", "60"]; current: Prefs.weFps <= 15 ? 0 : Prefs.weFps <= 30 ? 1 : 2; onPicked: i => Prefs.weFps = [15, 30, 60][i] } }
                MacRow { title: "Mute wallpaper sound"; divider: false; MacSwitch { checked: Prefs.weMuted; onToggled: v => Prefs.weMuted = v } }
            }
        }
    }
    Component {
        id: wifiPane
        MacPane {
            id: wfp
            icon: "wifi"; tone: "#0a84ff"; title: "Wi-Fi"
            Component.onCompleted: if (Net.wifi) Net.wifi.scannerEnabled = true
            Component.onDestruction: if (Net.wifi) Net.wifi.scannerEnabled = false
            property string asking: ""
            MacGroup {
                MacRow { icon: "wifi"; tone: "#0a84ff"; title: "Wi-Fi"; subtitle: Net.label; divider: false; MacSwitch { checked: Networking.wifiEnabled; onToggled: v => Networking.wifiEnabled = v } }
            }
            MacGroup {
                visible: Networking.wifiEnabled
                title: "Networks"
                footer: Net.wifi ? "" : "No Wi-Fi hardware found."
                Repeater {
                    model: Net.networks
                    Column {
                        id: netRow
                        required property var modelData
                        width: parent.width
                        MacRow {
                            title: modelData.name || "Hidden network"
                            subtitle: modelData.connected ? "Connected" : modelData.stateChanging ? "Connecting…" : modelData.known ? "Saved" : ""
                            clickable: !modelData.connected
                            onClicked: {
                                if (Net.secured(modelData) && !modelData.known) wfp.asking = modelData.name;
                                else modelData.connect();
                            }
                            Glyph { visible: modelData.connected; name: "check"; color: Theme.accent; font.pixelSize: 16 }
                            Glyph { visible: Net.secured(modelData); name: "lockFill"; color: Theme.dim; font.pixelSize: 14 }
                            Glyph { name: Net.strengthIcon(modelData); color: Theme.text; font.pixelSize: 17 }
                        }
                        Row {   // password
                            visible: wfp.asking === netRow.modelData.name
                            spacing: 8; leftPadding: 12; bottomPadding: 10
                            Rectangle {
                                width: 260; height: 28; radius: 7; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Theme.line
                                TextInput {
                                    id: psk
                                    anchors.fill: parent; anchors.margins: 6; echoMode: TextInput.Password; color: Theme.text
                                    font.family: Theme.ui; font.pixelSize: 13; clip: true
                                    onAccepted: { netRow.modelData.connectWithPsk(text); text = "" }
                                }
                            }
                            MacButton { text: "Join"; primary: true; onClicked: { netRow.modelData.connectWithPsk(psk.text); psk.text = "" } }
                        }
                    }
                }
            }
            MacGroup {
                MacRow { title: "Advanced network settings"; subtitle: "VPN, Ethernet, IP addresses"; divider: false; MacButton { text: "Open…"; onClicked: ShellState.run("nm-connection-editor") } }
            }
        }
    }
    Component {
        id: btPane
        MacPane {
            icon: "bluetooth"; tone: "#0a84ff"; title: "Bluetooth"
            readonly property var ad: Bluetooth.defaultAdapter
            Component.onCompleted: if (ad && ad.enabled) ad.discovering = true
            Component.onDestruction: if (ad) ad.discovering = false
            readonly property var devs: (Bluetooth.devices ? Bluetooth.devices.values : []).slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
            MacGroup {
                MacRow {
                    icon: "bluetooth"; tone: "#0a84ff"; title: "Bluetooth"; divider: false
                    subtitle: ad ? (ad.enabled ? (ad.discovering ? "Looking for devices…" : "On") : "Off") : "No Bluetooth hardware found"
                    MacSwitch { checked: !!(ad && ad.enabled); onToggled: v => { if (ad) { ad.enabled = v; if (v) ad.discovering = true } } }
                }
            }
            MacGroup {
                title: "Devices"
                visible: !!(ad && ad.enabled)
                Repeater {
                    model: devs
                    MacRow {
                        required property var modelData
                        icon: String(modelData.icon).indexOf("audio") >= 0 ? "headphones" : "bluetooth"; tone: modelData.connected ? "#0a84ff" : "#636366"
                        title: modelData.name || modelData.deviceName
                        subtitle: modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "") : modelData.paired ? "Not connected" : ""
                        MacButton {
                            text: modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"
                            onClicked: {
                                if (modelData.connected) modelData.disconnect();
                                else if (modelData.paired) modelData.connect();
                                else { modelData.trusted = true; modelData.pair() }
                            }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: soundPane
        MacPane {
            icon: "speaker"; tone: "#ff2d55"; title: "Sound"
            readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []
            readonly property var outs: nodes.filter(n => n.audio && n.isSink && !n.isStream)
            readonly property var ins: nodes.filter(n => n.audio && !n.isSink && !n.isStream)
            PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
            MacGroup {
                MacRow {
                    title: "Output volume"
                    Glyph { name: "mute"; color: Theme.dim; font.pixelSize: 15 }
                    MacSlider {
                        implicitWidth: 260
                        value: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Math.min(1, Pipewire.defaultAudioSink.audio.volume) : 0
                        onMoved: v => { if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.volume = v }
                    }
                    Glyph { name: "volume"; color: Theme.dim; font.pixelSize: 15 }
                }
                MacRow {
                    title: "Mute"; divider: false
                    MacSwitch {
                        checked: !!(Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio && Pipewire.defaultAudioSink.audio.muted)
                        onToggled: v => { if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.muted = v }
                    }
                }
            }
            MacGroup {
                title: "Output"
                Repeater {
                    model: outs
                    MacRow {
                        required property var modelData
                        title: modelData.description || modelData.nickname || modelData.name; clickable: true
                        onClicked: Pipewire.preferredDefaultAudioSink = modelData
                        Glyph { visible: Pipewire.defaultAudioSink === modelData; name: "check"; color: Theme.accent; font.pixelSize: 16 }
                    }
                }
            }
            MacGroup {
                title: "Input"
                Repeater {
                    model: ins
                    MacRow {
                        required property var modelData
                        title: modelData.description || modelData.nickname || modelData.name; clickable: true
                        onClicked: Pipewire.preferredDefaultAudioSource = modelData
                        Glyph { visible: Pipewire.defaultAudioSource === modelData; name: "check"; color: Theme.accent; font.pixelSize: 16 }
                    }
                }
            }
            MacGroup { MacRow { title: "More sound settings"; divider: false; MacButton { text: "Open…"; onClicked: ShellState.run("pavucontrol") } } }
        }
    }
    Component {
        id: notePane
        MacPane {
            icon: "bell"; tone: "#ff3b30"; title: "Notifications"; description: "Notifications show in the Pulse Island and in Controls."
            MacGroup {
                MacRow { icon: "moon"; tone: "#5e5ce6"; title: "Do Not Disturb"; subtitle: "Only urgent notifications appear"; MacSwitch { checked: Prefs.dnd; onToggled: v => Prefs.dnd = v } }
                MacRow { title: "Notifications waiting"; divider: false; Dim { text: Notifs.list.length } MacButton { text: "Clear All"; onClicked: Notifs.clearAll() } }
            }
        }
    }
    Component {
        id: focusPane
        MacPane {
            icon: "moon"; tone: "#5e5ce6"; title: "Focus"; description: "Quiet the notifications while you work."
            MacGroup {
                MacRow { icon: "moon"; tone: "#5e5ce6"; title: "Do Not Disturb"; subtitle: "Only urgent notifications appear"; divider: false; MacSwitch { checked: Prefs.dnd; onToggled: v => Prefs.dnd = v } }
            }
        }
    }
    Component {
        id: batteryPane
        MacPane {
            icon: "battery"; tone: "#30d158"; title: "Battery"
            MacGroup {
                visible: Sys.hasBattery
                MacRow { title: "Battery level"; Dim { text: Math.round(Sys.battery * 100) + "%" + (Sys.charging ? ", charging" : "") } }
                MacRow {
                    title: "Battery health"; divider: false
                    Dim { text: UPower.displayDevice && UPower.displayDevice.healthSupported ? Math.round(UPower.displayDevice.healthPercentage) + "%" : "Not reported" }
                }
            }
            MacGroup {
                title: "Energy mode"
                footer: "Low Power saves battery; High Power makes games and heavy apps faster."
                MacRow {
                    title: "Mode"; divider: false
                    MacSegmented {
                        options: PowerProfiles.hasPerformanceProfile ? ["Low Power", "Automatic", "High Power"] : ["Low Power", "Automatic"]
                        current: PowerProfiles.profile === PowerProfile.PowerSaver ? 0 : PowerProfiles.profile === PowerProfile.Performance ? 2 : 1
                        onPicked: i => PowerProfiles.profile = [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance][i]
                    }
                }
            }
        }
    }
    Component {
        id: keysPane
        MacPane {
            icon: "keyboard"; tone: "#8e8e93"; title: "Keyboard"
            MacGroup {
                title: "Input sources"
                footer: "Switch between them with Alt+Shift, or click EN/DA in the PulseBar."
                MacRow { title: "Current"; divider: false; Dim { text: Sys.layoutName + " (" + Sys.layout + ")" } MacButton { text: "Switch"; onClicked: Sys.nextLayout() } }
            }
            MacGroup {
                title: "Keyboard shortcuts"
                Repeater {
                    model: [["Super", "Open Grove"], ["Super + Space or Alt + Space", "Search apps, files and the web"], ["Super + ↑ or F3", "Overview: all windows and desktops"], ["Super + I", "System Settings"], ["Super + A", "Controls"],
                            ["Super + W", "Widgets panel"], ["Super + Shift + W", "Edit desktop widgets"], ["Super + Return", "Terminal"], ["Super + E", "Files"], ["Super + B", "Browser"],
                            ["Super + Q", "Close window"], ["Super + M", "Minimize to the PulseBar"], ["F11 or Super + F", "Full screen"], ["Super + V", "Float window"],
                            ["Super + L", "Lock"], ["Super + Tab (hold Super)", "Switch apps"], ["Super + Ctrl + ← / →", "Window to the left / right half"],
                            ["Super + Ctrl + ↑ / ↓", "Fill the screen / old size"], ["Drag a window to an edge", "Tile it (top: fill, corners: quarters)"],
                            ["Super + 1…9", "Workspaces"], ["Super + Ctrl + 1…9", "Move window to a workspace"],
                            ["Super + Shift + 3", "Screenshot (saved in Pictures)"], ["Super + Shift + 4", "Screenshot an area"], ["Print", "Copy an area"], ["Alt + Shift", "Switch keyboard layout"]]
                    MacRow {
                        required property var modelData
                        title: modelData[1]
                        Rectangle {
                            width: kt.implicitWidth + 14; height: 22; radius: 5; color: Qt.rgba(1, 1, 1, 0.1); border.width: 1; border.color: Theme.line
                            Text { id: kt; anchors.centerIn: parent; text: modelData[0]; color: Theme.text; font.family: Theme.ui; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }
}
