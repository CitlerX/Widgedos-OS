pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wallpaper Engine on Linux (linux-wallpaperengine): finds the Workshop wallpapers you have in Steam
// and plays the chosen one behind the Widgdows desktop on every screen.
Singleton {
    id: we
    property var items: []            // [{ id, title, preview }]
    property bool available: false    // linux-wallpaperengine is installed
    readonly property bool active: Prefs.wallpaper.startsWith("we:")
    readonly property string current: active ? Prefs.wallpaper.slice(3) : ""

    // Steam libraries: the default ones and any extra library folders, also Flatpak Steam
    readonly property string scan: `
command -v linux-wallpaperengine >/dev/null && echo "#available"
for s in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
  [ -d "$s/steamapps" ] || continue; echo "$s"
  grep -o '"path"[[:space:]]*"[^"]*"' "$s/steamapps/libraryfolders.vdf" 2>/dev/null | sed 's/.*"path"[[:space:]]*"\\(.*\\)"/\\1/'
done | sort -u | while read -r lib; do
  for d in "$lib"/steamapps/workshop/content/431960/*/; do
    [ -f "$d/project.json" ] || continue
    id=$(basename "$d")
    t=$(grep -o '"title"[[:space:]]*:[[:space:]]*"[^"]*"' "$d/project.json" | head -n1 | sed 's/.*:[[:space:]]*"\\(.*\\)"/\\1/')
    p=$(ls "$d"preview.* 2>/dev/null | head -n1)
    printf '%s\\t%s\\t%s\\n' "$id" "$t" "$p"
  done
done`
    function refresh() { lister.running = true }
    Process {
        id: lister
        command: ["sh", "-c", we.scan]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []; let avail = false; const seen = {};
                for (const line of text.split("\n")) {
                    if (line === "#available") { avail = true; continue }
                    const f = line.split("\t");
                    if (f.length < 3 || seen[f[0]]) continue;
                    seen[f[0]] = true;
                    out.push({ id: f[0], title: f[1] || f[0], preview: f[2] ? "file://" + f[2] : "" });
                }
                we.available = avail; we.items = out;
            }
        }
    }
    Component.onCompleted: refresh()

    // one player for all screens; restarted when the choice or the screens change
    readonly property var cmd: {
        if (!active || !available) return [];
        const c = ["linux-wallpaperengine", "--fps", String(Prefs.weFps), "--scaling", "fill"];
        if (Prefs.weMuted) c.push("--silent");
        for (const s of Quickshell.screens) c.push("--screen-root", s.name, "--bg", current);
        return c;
    }
    Process {
        id: player
        command: we.cmd
        running: we.cmd.length > 0
        onExited: (code, status) => { if (we.cmd.length > 0) restart.start() }   // crashed: try again shortly
    }
    Timer { id: restart; interval: 3000; onTriggered: { player.running = false; player.running = we.cmd.length > 0 } }
    onCmdChanged: { player.running = false; player.running = cmd.length > 0 }
}
