pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Saved Widgdows settings: ~/.config/widgdows/settings.json
Singleton {
    property alias wallpaper: data.wallpaper        // "widgdows" or "we:<workshop id>"
    property alias weFps: data.weFps
    property alias weMuted: data.weMuted

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/widgdows/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: data
            property string wallpaper: "widgdows"
            property int weFps: 30
            property bool weMuted: true
        }
    }
}
