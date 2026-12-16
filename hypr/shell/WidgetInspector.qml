import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// The widget editor's style panel: colour, how strong the glass is, corners, font, size,
// the widget's own settings, and duplicate / reset / remove
Item {
    id: ins
    property real s: 1
    readonly property var it: Widgets.itemOf(Widgets.selected)
    readonly property var kind: it ? Widgets.kind(it.type) : null
    visible: !!it
    width: 330; height: Math.min(col.implicitHeight + 36, 820, parent ? parent.height - y - 24 : 820)   // fits small screens
    GlassPanel { anchors.fill: parent; radius: 26; bezel: 22; fill: 0.82; tint: 0.04 }
    MouseArea { anchors.fill: parent }

    // the system file chooser (zenity) for pictures and folders
    property string pickKey: ""
    function pick(key, what) {
        pickKey = key;
        chooser.command = what === "folder" ? ["zenity", "--file-selection", "--directory", "--title=Choose a folder of pictures"]
            : ["zenity", "--file-selection", "--title=Choose a picture", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp *.gif *.svg"];
        chooser.running = true;
    }
    Process {
        id: chooser
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p && ins.it) Widgets.setStyle(ins.it.id, ins.pickKey, p) } }
    }
    component Label: Text { color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12; font.weight: Font.DemiBold }
    Flickable {
        anchors.fill: parent; anchors.margins: 18; contentHeight: col.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
    ColumnLayout {
        id: col
        width: parent.width
        spacing: 10
        RowLayout {
            Text { Layout.fillWidth: true; text: ins.kind ? ins.kind.name : ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 17; font.weight: Font.Bold }
            Glyph { name: "close"; font.pixelSize: 18; color: Theme.dim; TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.selected = "" } }
        }
        Label { text: "Colour" }
        Flow {
            Layout.fillWidth: true; spacing: 7
            Repeater {
                model: Theme.swatches
                Rectangle {
                    required property string modelData
                    width: 22; height: 22; radius: 11
                    color: modelData || "transparent"
                    border.width: (ins.it && (ins.it.hue || "") === modelData) ? 2.5 : 1
                    border.color: (ins.it && (ins.it.hue || "") === modelData) ? "white" : Qt.rgba(1, 1, 1, 0.3)
                    Text { visible: !modelData; anchors.centerIn: parent; text: "A"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 11; font.weight: Font.Bold }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.setStyle(ins.it.id, "hue", modelData) }
                }
            }
        }
        Label { text: "Glass colour strength" }
        MacSlider {
            Layout.fillWidth: true
            value: ins.it && ins.it.strength !== undefined ? ins.it.strength / 0.9 : 0.5
            onMoved: v => Widgets.setStyle(ins.it.id, "strength", Math.round(v * 90) / 100)
        }
        Label { text: "Corners" }
        MacSegmented {
            readonly property var radii: [8, 20, 34, 90]
            options: ["Square", "Soft", "Round", "Pill"]
            current: { const r = ins.it && ins.it.radius !== undefined ? ins.it.radius : 34; let b = 0; for (let i = 0; i < 4; i++) if (Math.abs(radii[i] - r) < Math.abs(radii[b] - r)) b = i; return b }
            onPicked: i => Widgets.setStyle(ins.it.id, "radius", radii[i])
        }
        Label { text: "Finish" }
        Flow {
            Layout.fillWidth: true; spacing: 6
            Repeater {
                model: ["", "gloss", "frost", "neu", "metal", "holo", "grain", "neon", "crt", "aurora", "shimmer", "grid", "stripes", "carbon", "outline"]
                Item {
                    required property string modelData
                    width: 40; height: 30
                    Rectangle { anchors.fill: parent; radius: 8; color: Qt.rgba(1, 1, 1, 0.1) }
                    Finish { anchors.fill: parent; fin: modelData; radius: 8; tone: "#3a3d44" }
                    Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.width: (ins.it && (ins.it.fin || "") === modelData) ? 2.5 : 0; border.color: Theme.accent }
                    Text { visible: !modelData; anchors.centerIn: parent; text: "Glass"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 9 }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.setStyle(ins.it.id, "fin", modelData) }
                    HoverHandler { id: fh }
                    ToolTipText { visible: fh.hovered; text: modelData ? modelData.charAt(0).toUpperCase() + modelData.slice(1) : "Liquid glass" }
                }
            }
        }
        Label { text: "Font" }
        MacSegmented {
            readonly property var keys: ["", "doto", "serif", "mono"]
            options: ["Inter", "Dots", "Serif", "Mono"]
            current: Math.max(0, keys.indexOf(ins.it ? (ins.it.font || "") : ""))
            onPicked: i => Widgets.setStyle(ins.it.id, "font", keys[i])
        }
        Label { text: "Size" }
        MacSlider {
            Layout.fillWidth: true
            value: ((ins.it && ins.it.scale ? ins.it.scale : 1) - 0.6) / 1.0
            onMoved: v => Widgets.setStyle(ins.it.id, "scale", Math.round((0.6 + v) * 100) / 100)
        }
        // the widget's own settings (time zones, a name, a date…)
        Repeater {
            model: ins.kind && ins.kind.fields ? ins.kind.fields : []
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true; spacing: 4
                Label { text: modelData[1]; textFormat: Text.PlainText }
                RowLayout {   // pick a picture or a folder
                    visible: modelData[3] === "file" || modelData[3] === "folder"
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; elide: Text.ElideLeft; text: ins.it && ins.it[modelData[0]] ? ins.it[modelData[0]] : "None"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 12 }
                    MacButton { text: "Choose…"; onClicked: ins.pick(modelData[0], modelData[3]) }
                    MacButton { visible: !!(ins.it && ins.it[modelData[0]]); text: "Clear"; onClicked: Widgets.setStyle(ins.it.id, modelData[0], "") }
                }
                Rectangle {   // several lines (notes, HTML)
                    visible: modelData[3] === "area"
                    Layout.fillWidth: true; implicitHeight: 120; radius: 7; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Theme.line
                    Flickable {
                        id: af
                        anchors.fill: parent; anchors.margins: 6; clip: true; contentHeight: area.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                        TextEdit {
                            id: area
                            // the whole box takes the click
                            width: af.width; height: Math.max(implicitHeight, af.height); wrapMode: TextEdit.Wrap
                            color: Theme.text; selectByMouse: true; selectionColor: Theme.accent
                            font.family: modelData[0] === "html" ? "monospace" : Theme.ui; font.pixelSize: 12
                            text: ins.it && ins.it[modelData[0]] !== undefined ? String(ins.it[modelData[0]]) : ""
                            // saved shortly after typing stops, so nothing is lost when the editor closes
                            // remembers which widget was edited, in case another one is picked before it saves
                            onTextChanged: if (activeFocus && ins.it) { saveLater.wid = ins.it.id; saveLater.value = text; saveLater.restart() }
                            onEditingFinished: if (saveLater.running) { saveLater.stop(); saveLater.triggered() }
                            Timer { id: saveLater; interval: 700; property string wid; property string value; onTriggered: Widgets.setStyle(wid, modelData[0], value) }
                            Text { visible: !area.text; text: modelData[2]; textFormat: Text.PlainText; color: Theme.dim; font: area.font; width: parent.width; wrapMode: Text.Wrap }
                        }
                    }
                }
                Rectangle {
                    visible: !(modelData[3] === "file" || modelData[3] === "folder" || modelData[3] === "area")
                    Layout.fillWidth: true; implicitHeight: 28; radius: 7; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Theme.line
                    TextInput {
                        id: fld
                        anchors.fill: parent; anchors.margins: 6; clip: true; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13
                        selectByMouse: true; selectionColor: Theme.accent
                        // the Discord token is handed to the live-data helper and never saved with the layout
                        echoMode: modelData[0] === "token" ? TextInput.Password : TextInput.Normal
                        text: ins.it && modelData[0] !== "token" ? String(ins.it[modelData[0]] !== undefined ? ins.it[modelData[0]] : "") : ""
                        onEditingFinished: { if (modelData[0] === "token") { if (text.trim()) Feeds.setDiscordToken(text.trim()); text = "" } else Widgets.setStyle(ins.it.id, modelData[0], text.trim()) }
                        Text { visible: !fld.text; text: modelData[2]; textFormat: Text.PlainText; color: Theme.dim; font: fld.font }
                    }
                }
            }
        }
        RowLayout {
            Layout.topMargin: 4; spacing: 8
            MacButton { text: "Duplicate"; onClicked: Widgets.duplicate(ins.it.id) }
            MacButton { text: "Reset style"; onClicked: Widgets.clearStyle(ins.it.id) }
            Item { Layout.fillWidth: true }
            MacButton { text: "Remove"; onClicked: { const id = ins.it.id; Widgets.selected = ""; Widgets.remove(id) } }
        }
    }
    }
}
