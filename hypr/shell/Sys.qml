pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower

// Live system numbers for widgets: processor, memory, battery, keyboard layout, trash
Singleton {
    id: sys
    property real cpu: 0
    property real ram: 0
    property string layout: "EN"
    property string layoutName: "English"
    property int trash: 0
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: !!(bat && bat.isPresent && bat.isLaptopBattery)
    readonly property real battery: bat ? (bat.percentage > 1 ? bat.percentage / 100 : bat.percentage) : 0
    readonly property bool charging: !!(bat && (bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged))

    property var last: [0, 0]
    FileView { id: stat; path: "/proc/stat" }
    FileView { id: mem; path: "/proc/meminfo" }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            stat.reload(); mem.reload();
            const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
            if (sys.last[1]) sys.cpu = Math.max(0, Math.min(1, 1 - (idle - sys.last[0]) / (total - sys.last[1])));
            sys.last = [idle, total];
            const m = {}; for (const l of mem.text().split("\n")) { const p = l.split(/:\s+/); if (p.length > 1) m[p[0]] = parseInt(p[1]) }
            if (m.MemTotal) sys.ram = 1 - (m.MemAvailable || 0) / m.MemTotal;
            trashCount.running = true;
        }
    }
    Process { id: trashCount; command: ["sh", "-c", "ls -A \"$HOME/.local/share/Trash/files\" 2>/dev/null | wc -l"]; stdout: StdioCollector { onStreamFinished: sys.trash = parseInt(text) || 0 } }
    // keyboard layout (Alt+Shift switches between Danish and English)
    Process {
        id: kb; running: true
        // the main keyboard's layout (the last keyboard listed is not always the one you type on)
        command: ["sh", "-c", "hyprctl devices -j | awk -F'\"' '/\"active_keymap\"/ {k = $4} /\"main\": *true/ {print k; exit}'"]
        stdout: StdioCollector { onStreamFinished: sys.setLayout(text.trim()) }
    }
    function setLayout(name) {
        if (!name) return;
        layoutName = name.replace(/\s*\(.*\)/, "");
        const codes = { "Danish": "DA", "English": "EN", "German": "DE", "Swedish": "SV", "Norwegian": "NO", "French": "FR", "Spanish": "ES" };
        layout = codes[layoutName.split(" ")[0]] || layoutName.slice(0, 2).toUpperCase();
    }
    function nextLayout() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); kbLater.start() }
    Timer { id: kbLater; interval: 300; onTriggered: kb.running = true }
    // Alt+Shift switches send an event; a trip to another console (Ctrl+Alt+F3) resets the layout without one
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "activelayout") kbLater.restart() } }
    Timer { interval: 10000; running: true; repeat: true; onTriggered: kb.running = true }
}
