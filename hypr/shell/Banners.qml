import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// The macOS layout's notifications: glass banners that slide in at the top right, under the menu bar, and leave
// after a few seconds (not while the pointer is on them). Click one to open it. (Orchard shows them in the island.)
PanelWindow {
    id: win
    visible: Prefs.mac && list.count > 0
    readonly property real s: Math.max(0.6, (screen ? screen.height : 1080) / 1080)
    anchors { top: true; right: true }
    margins { top: 40 * s; right: 10 * s }
    implicitWidth: 370 * s
    implicitHeight: Math.max(1, col.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "widgdows-banners"
    color: "transparent"

    ListModel { id: list }
    Connections {
        target: Notifs
        function onArrived(n) {
            if (!Prefs.mac || (Prefs.dnd && n.urgency !== 2)) return;
            list.insert(0, { nid: n.id, app: n.appName || "", title: n.summary || "", body: (n.body || "").replace(/<[^>]*>/g, ""),
                             icon: n.appIcon || "", image: n.image || "", ms: n.urgency === 2 ? 0 : 5500 });
            while (list.count > 3) list.remove(list.count - 1);
        }
    }

    Column {
        id: col
        width: parent.width; spacing: 8 * win.s
        move: Transition { NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic } }
        Repeater {
            model: list
            Item {
                id: card
                required property int index
                required property int nid
                readonly property var note: Notifs.list.find(x => x.id === nid) || null
                required property string app
                required property string title
                required property string body
                required property string icon
                required property string image
                required property int ms
                width: col.width; height: 72 * win.s + (body ? Math.min(2, Math.ceil(bodyText.implicitWidth / bodyText.width)) * 16 * win.s : 0)
                property real slide: 1
                Component.onCompleted: slide = 0
                Behavior on slide { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                transform: Translate { x: card.slide * (col.width + 20 * win.s) }
                function done() { if (index >= 0 && index < list.count) list.remove(index) }
                Timer { running: card.ms > 0 && !hov.hovered; interval: card.ms; onTriggered: card.done() }

                GlassPanel { anchors.fill: parent; radius: 18 * win.s; bezel: 16 * win.s; fill: 0.78; tint: 0.05 }
                IconImage {
                    id: ic
                    x: 12 * win.s; y: 12 * win.s; width: 36 * win.s; height: width; asynchronous: true
                    source: card.image ? card.image : Quickshell.iconPath(card.icon || card.app.toLowerCase(), "dialog-information")
                }
                Text {
                    x: ic.x + ic.width + 10 * win.s; y: 10 * win.s; width: card.width - x - 50 * win.s; elide: Text.ElideRight
                    text: card.title || card.app; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13.5 * win.s; font.weight: Font.DemiBold
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: 12 * win.s; y: 11 * win.s
                    text: "now"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 11.5 * win.s
                }
                Text {
                    id: bodyText
                    x: ic.x + ic.width + 10 * win.s; y: 30 * win.s; width: card.width - x - 14 * win.s
                    text: card.body || card.app; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    color: Qt.rgba(1, 1, 1, 0.78); font.family: Theme.ui; font.pixelSize: 12.5 * win.s
                }
                // close, on hover (top left, like macOS)
                Rectangle {
                    visible: hov.hovered
                    x: -6 * win.s; y: -6 * win.s; width: 20 * win.s; height: width; radius: width / 2
                    color: Qt.rgba(0.22, 0.22, 0.24, 0.96); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                    Glyph { anchors.centerIn: parent; name: "close"; font.pixelSize: 12 * win.s }
                    TapHandler { onTapped: { if (card.note) card.note.dismiss(); card.done() } }
                }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        const n = card.note, a = n ? n.actions.find(x => x.identifier === "default") : null;
                        if (a) a.invoke();
                        card.done();
                    }
                }
                DragHandler {   // swipe it away to the right
                    target: null; xAxis.enabled: true; yAxis.enabled: false
                    onActiveChanged: if (!active && activeTranslation.x > 60 * win.s) card.done()
                }
            }
        }
    }
}
