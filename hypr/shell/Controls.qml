import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire

// Controls: one glass panel for Wi-Fi, Bluetooth, sound, brightness, dark mode, music and notifications
PanelWindow {
    id: win
    visible: ShellState.controlsOpen || panel.opacity > 0
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-controls"
    WlrLayershell.keyboardFocus: ShellState.controlsOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }
    property int bright: -2           // -2: not read yet, -1: no backlight
    Process {
        id: readBright
        command: ["sh", "-c", "brightnessctl -m -c backlight 2>/dev/null | head -n1 | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector { onStreamFinished: win.bright = text.trim() === "" ? -1 : parseInt(text) }
    }
    Timer { id: setBright; interval: 60; property int v: 0; onTriggered: Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", v + "%"]) }
    Process { id: nightOn; command: ["sh", "-c", "pkill hyprsunset; hyprsunset -t 4200 >/dev/null 2>&1 &"] }
    Process { id: nightOff; command: ["pkill", "hyprsunset"] }
    Connections {
        target: ShellState
        function onControlsOpenChanged() { if (ShellState.controlsOpen) readBright.running = true }
    }
    readonly property var btDev: {
        for (const d of (Bluetooth.devices ? Bluetooth.devices.values : [])) if (d.connected) return d;
        return null;
    }

    MouseArea { anchors.fill: parent; enabled: ShellState.controlsOpen; onClicked: ShellState.controlsOpen = false }

    Item {
        id: panel
        width: 400 * win.s
        height: col.implicitHeight + 40 * win.s
        anchors.right: parent.right; anchors.rightMargin: (Prefs.mac ? 8 : 18) * win.s
        // Orchard: above the PulseBar. macOS layout: under the menu bar, like Control Center
        y: Prefs.mac ? (ShellState.controlsOpen ? 40 : 20) * win.s : parent.height - height - (ShellState.controlsOpen ? 96 : 60) * win.s
        opacity: ShellState.controlsOpen ? 1 : 0
        scale: ShellState.controlsOpen ? 1 : 0.95; transformOrigin: Prefs.mac ? Item.TopRight : Item.BottomRight
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
        Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        GlassPanel { anchors.fill: parent; radius: 32 * win.s; bezel: 28 * win.s; fill: 0.68; tint: 0.04 }
        MouseArea { anchors.fill: parent }
        focus: ShellState.controlsOpen
        Keys.onEscapePressed: ShellState.controlsOpen = false

        ColumnLayout {
            id: col
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 20 * win.s
            spacing: 12 * win.s

            GridLayout {
                Layout.fillWidth: true; columns: 4; columnSpacing: 10 * win.s; rowSpacing: 10 * win.s
                Tile {
                    s: win.s; Layout.columnSpan: 2; Layout.fillWidth: true
                    icon: Net.wired ? "ethernet" : Networking.wifiEnabled ? "wifi" : "wifiOff"; title: Net.wired ? "Network" : "Wi-Fi"; detail: Net.label; lit: Networking.wifiEnabled || !!Net.wired
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                    onMore: ShellState.openSettings("wifi")
                }
                Tile {
                    s: win.s; Layout.columnSpan: 2; Layout.fillWidth: true
                    readonly property var ad: Bluetooth.defaultAdapter
                    icon: ad && ad.enabled ? "bluetooth" : "bluetoothOff"; title: "Bluetooth"
                    detail: win.btDev ? (win.btDev.name || win.btDev.deviceName) : (ad && ad.enabled ? "On" : "Off"); lit: !!(ad && ad.enabled)
                    onToggled: if (ad) ad.enabled = !ad.enabled
                    onMore: ShellState.openSettings("bluetooth")
                }
                Tile { s: win.s; wide: false; Layout.fillWidth: true; icon: Prefs.dnd ? "bellOff" : "bell"; lit: Prefs.dnd; onToggled: Prefs.dnd = !Prefs.dnd }
                Tile {
                    s: win.s; wide: false; Layout.fillWidth: true; icon: "darkMode"; lit: Prefs.darkMode
                    onToggled: {
                        Prefs.darkMode = !Prefs.darkMode;
                        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", Prefs.darkMode ? "prefer-dark" : "default"]);
                    }
                }
                Tile {
                    s: win.s; wide: false; Layout.fillWidth: true; icon: "moon"; lit: Prefs.nightShift
                    onToggled: { Prefs.nightShift = !Prefs.nightShift; (Prefs.nightShift ? nightOn : nightOff).running = true }
                }
                Tile { s: win.s; wide: false; Layout.fillWidth: true; icon: "image"; lit: false; onToggled: ShellState.run("sleep 0.4; grim -g \"$(slurp)\" - | wl-copy && notify-send -a Screenshot 'Screenshot copied'") }
            }

            // sliders
            Rectangle {
                Layout.fillWidth: true; implicitHeight: sl.implicitHeight + 26 * win.s; radius: 20 * win.s
                color: Qt.rgba(1, 1, 1, 0.09); border.width: 1; border.color: Theme.line
                ColumnLayout {
                    id: sl; anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 16 * win.s; spacing: 10 * win.s
                    Text { visible: win.bright >= 0; text: "Display"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.DemiBold }
                    RowLayout {
                        visible: win.bright >= 0; spacing: 10 * win.s
                        Glyph { name: "brightness"; font.pixelSize: 18 * win.s; color: Theme.dim }
                        MacSlider {
                            Layout.fillWidth: true; value: win.bright / 100
                            onMoved: v => { win.bright = Math.max(1, Math.round(v * 100)); setBright.v = win.bright; setBright.restart() }
                        }
                    }
                    Text {   // desktop monitors and virtual machines have no backlight the computer can set
                        visible: win.bright === -1; Layout.fillWidth: true; wrapMode: Text.WordWrap
                        text: "Brightness: this screen sets its own brightness (use its buttons)."
                        color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * win.s
                    }
                    Text { text: "Sound"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.DemiBold }
                    RowLayout {
                        spacing: 10 * win.s
                        Glyph {
                            name: win.sink && win.sink.audio && win.sink.audio.muted ? "mute" : "volume"; font.pixelSize: 18 * win.s; color: Theme.dim
                            TapHandler { onTapped: if (win.sink && win.sink.audio) win.sink.audio.muted = !win.sink.audio.muted }
                        }
                        Text { visible: !win.sink; text: "No sound device found"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 13 * win.s }
                        MacSlider {
                            visible: !!win.sink
                            Layout.fillWidth: true
                            value: win.sink && win.sink.audio ? Math.min(1, win.sink.audio.volume) : 0
                            onMoved: v => { if (win.sink && win.sink.audio) { win.sink.audio.muted = false; win.sink.audio.volume = v } }
                        }
                        Glyph { name: "chevronR"; font.pixelSize: 16 * win.s; color: Theme.dim; TapHandler { onTapped: ShellState.openSettings("sound") } }
                    }
                }
            }

            // music
            Rectangle {
                visible: !!Player.active
                Layout.fillWidth: true; implicitHeight: 74 * win.s; radius: 20 * win.s
                color: Qt.rgba(1, 1, 1, 0.09); border.width: 1; border.color: Theme.line
                RowLayout {
                    anchors.fill: parent; anchors.margins: 12 * win.s; spacing: 12 * win.s
                    ClippingRectangle {
                        Layout.preferredWidth: 50 * win.s; Layout.preferredHeight: 50 * win.s; radius: 10 * win.s; color: "#333"
                        Image { anchors.fill: parent; source: Player.art; fillMode: Image.PreserveAspectCrop; sourceSize.width: 128 }
                    }
                    Column {
                        Layout.fillWidth: true
                        Text { width: parent.width; elide: Text.ElideRight; text: Player.title; color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s; font.weight: Font.DemiBold }
                        Text { width: parent.width; elide: Text.ElideRight; text: Player.artist; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * win.s }
                    }
                    Glyph { name: "prev"; font.pixelSize: 22 * win.s; TapHandler { onTapped: Player.prev() } }
                    Glyph { name: Player.playing ? "pause" : "play"; font.pixelSize: 26 * win.s; TapHandler { onTapped: Player.toggle() } }
                    Glyph { name: "next"; font.pixelSize: 22 * win.s; TapHandler { onTapped: Player.next() } }
                }
            }

            // notifications
            RowLayout {
                visible: Notifs.list.length > 0
                Text { text: "Notifications"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.DemiBold }
                Item { Layout.fillWidth: true }
                Text { text: "Clear"; color: Theme.accent; font.family: Theme.ui; font.pixelSize: 13 * win.s; TapHandler { onTapped: Notifs.clearAll() } }
            }
            Repeater {
                model: Notifs.list.slice().reverse().slice(0, 4)
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; implicitHeight: 62 * win.s; radius: 18 * win.s
                    color: Qt.rgba(1, 1, 1, 0.09); border.width: 1; border.color: Theme.line
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 12 * win.s; spacing: 10 * win.s
                        Glyph { name: "bell"; font.pixelSize: 18 * win.s; color: Theme.dim }
                        Column {
                            Layout.fillWidth: true
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.summary || modelData.appName; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * win.s; font.weight: Font.DemiBold }
                            Text { width: parent.width; elide: Text.ElideRight; text: (modelData.body || modelData.appName || "").replace(/<[^>]*>/g, ""); color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 * win.s }
                        }
                        Glyph { name: "close"; font.pixelSize: 16 * win.s; color: Theme.dim; TapHandler { onTapped: modelData.dismiss() } }
                    }
                    TapHandler {
                        onTapped: {
                            const a = modelData.actions.find(x => x.identifier === "default");
                            if (a) a.invoke(); else modelData.dismiss();
                            ShellState.controlsOpen = false;
                        }
                    }
                }
            }

            // bottom row: battery, settings, lock, power
            RowLayout {
                Layout.fillWidth: true; spacing: 8 * win.s
                Text {
                    visible: Sys.hasBattery
                    text: Math.round(Sys.battery * 100) + "%" + (Sys.charging ? " ⚡" : "")
                    color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * win.s; font.weight: Font.DemiBold
                }
                Item { Layout.fillWidth: true }
                Repeater {
                    model: [["cog", () => ShellState.openSettings("general")], ["lock", () => ShellState.run("hyprlock -c /usr/share/widgdows/hyprlock.conf")],
                            ["logout", () => ShellState.run("hyprctl dispatch 'hl.dsp.exit()'")],
                            ["restart", () => ShellState.run("systemctl reboot")], ["power", () => ShellState.run("systemctl poweroff")]]
                    Rectangle {
                        required property var modelData
                        width: 40 * win.s; height: width; radius: width / 2; color: Qt.rgba(1, 1, 1, ph.hovered ? 0.2 : 0.1)
                        Glyph { anchors.centerIn: parent; name: modelData[0]; font.pixelSize: 19 * win.s }
                        HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: modelData[1]() }
                    }
                }
            }
        }
    }
}
