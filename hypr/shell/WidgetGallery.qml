import QtQuick
import QtQuick.Layouts

// The widget gallery (edit mode): every widget as a small live preview; click to put it on the desktop
Item {
    id: g
    property real s: 1
    property Item glass: null
    height: 300 * s
    property alias tab: tabState.value
    property string find: ""
    property var place: null           // (w, h) => [fx, fy]: a free spot on the desktop for a new widget
    QtObject { id: tabState; property string value: Widgets.galleryTab }
    GlassPanel { anchors.fill: parent; radius: 34 * g.s; bezel: 30 * g.s; fill: 0.80; tint: 0.04 }
    MouseArea { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 22 * g.s; spacing: 12 * g.s
        RowLayout {
            spacing: 6 * g.s
            Repeater {
                model: ["Widgets", "Presets", "Colours"]
                Rectangle {
                    required property string modelData
                    implicitWidth: tl.implicitWidth + 28 * g.s; implicitHeight: 34 * g.s; radius: height / 2
                    color: g.tab === modelData ? Qt.rgba(1, 1, 1, 0.22) : "transparent"
                    Text { id: tl; anchors.centerIn: parent; text: modelData; color: Theme.text; font.family: Theme.ui; font.pixelSize: 17 * g.s; font.weight: Font.Bold }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: g.tab = modelData }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
            Rectangle {
                visible: g.tab === "Widgets"
                implicitWidth: 220 * g.s; implicitHeight: 32 * g.s; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.1); border.width: 1; border.color: Theme.line
                Glyph { x: 10 * g.s; anchors.verticalCenter: parent.verticalCenter; name: "search"; font.pixelSize: 16 * g.s; color: Theme.dim }
                TextInput {
                    id: fi
                    anchors.fill: parent; anchors.leftMargin: 34 * g.s; anchors.rightMargin: 12 * g.s; verticalAlignment: TextInput.AlignVCenter; clip: true
                    color: Theme.text; font.family: Theme.ui; font.pixelSize: 14 * g.s; onTextChanged: g.find = text
                    Text { visible: !fi.text; anchors.verticalCenter: parent.verticalCenter; text: Widgets.kinds.length + " widgets"; color: Theme.dim; font: fi.font }
                }
            }
            Text { text: g.tab === "Widgets" ? "  Click a widget to add it" : g.tab === "Colours" ? "  Colour every widget at once, and the accent colour" : "  A preset is a whole desktop: widgets, their style, layout, wallpaper and colour"; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 14 * g.s }
            Item { Layout.fillWidth: true }
            Text {
                text: "Reset layout"; color: Theme.accent; font.family: Theme.ui; font.pixelSize: 14 * g.s
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.reset() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
        ListView {
            visible: g.tab === "Widgets"
            Layout.fillWidth: true; Layout.fillHeight: true
            orientation: ListView.Horizontal; spacing: 16 * g.s; clip: true
            model: Widgets.kinds.filter(k => !g.find || k.name.toLowerCase().indexOf(g.find.toLowerCase()) >= 0)
            delegate: Item {
                id: cell
                required property var modelData
                readonly property real k: Math.min(0.5, 150 / modelData.h)
                width: modelData.w * g.s * k; height: ListView.view.height
                Item {
                    width: modelData.w * g.s; height: modelData.h * g.s
                    scale: cell.k * (h.hovered ? 1.06 : 1); transformOrigin: Item.TopLeft
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    WidgetView { type: modelData.type; s: g.s; glass: g.glass; config: Object.assign({ id: "", note: "", type: modelData.type }, modelData.opts || {}); enabled: false }
                }
                Text {
                    anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * g.s
                }
                HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { const p = g.place ? g.place(modelData.w * g.s * ((modelData.opts || {}).scale || 1), modelData.h * g.s) : [0.42, 0.30]; Widgets.selected = Widgets.add(modelData.type, p[0], p[1], modelData.opts) } }
            }
        }
            // presets: built-in ones, yours, and "save this desktop"
        ListView {
            visible: g.tab === "Presets"
            Layout.fillWidth: true; Layout.fillHeight: true
            orientation: ListView.Horizontal; spacing: 16 * g.s; clip: true
            model: Widgets.builtIn.concat(Widgets.userPresets).concat([{ save: true }])
            delegate: Item {
                id: pc
                required property var modelData
                width: 250 * g.s; height: ListView.view.height
                Rectangle {   // a little map of the desktop
                    id: map
                    visible: !pc.modelData.save
                    width: parent.width; height: 141 * g.s; radius: 14 * g.s; clip: true
                    color: Qt.rgba(1, 1, 1, ph.hovered ? 0.16 : 0.09); border.width: 1; border.color: Theme.line
                    Rectangle { visible: pc.modelData.layout === "mac"; width: parent.width; height: 5 * g.s; color: Qt.rgba(1, 1, 1, 0.45) }
                    Repeater {
                        model: pc.modelData.items || []
                        Rectangle {
                            required property var modelData
                            readonly property var k: Widgets.kind(modelData.type)
                            readonly property real f: map.width / 1920 * (modelData.scale || 1)
                            x: modelData.x * map.width; y: modelData.y * map.height
                            width: k.w * (modelData.wide ? 1.1 : modelData.small ? 0.53 : 1) * f; height: k.h * (modelData.wide ? 0.71 : modelData.small ? 0.57 : 1) * f
                            radius: 3 * g.s
                            color: modelData.hue || Theme.hues[k.hue] || "#8e8e93"; opacity: k.glass === false ? 0.5 : 0.85
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: 4 * g.s; width: parent.width * 0.4; height: 7 * g.s; radius: 3 * g.s; color: Qt.rgba(1, 1, 1, 0.35) }
                    HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.applyPreset(pc.modelData) }
                }
                Rectangle {   // delete one of yours
                    visible: !!pc.modelData.file
                    x: map.width - 26 * g.s; y: 6 * g.s; width: 20 * g.s; height: width; radius: width / 2; color: Qt.rgba(0, 0, 0, 0.55)
                    Glyph { anchors.centerIn: parent; name: "close"; font.pixelSize: 13 * g.s }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.deletePreset(pc.modelData) }
                }
                Text {
                    visible: !pc.modelData.save
                    anchors.top: map.bottom; anchors.topMargin: 8 * g.s; anchors.horizontalCenter: parent.horizontalCenter
                    text: pc.modelData.name || ""; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * g.s
                }
                Column {   // save the current desktop as a preset
                    visible: !!pc.modelData.save
                    width: parent.width; spacing: 10 * g.s
                    Rectangle {
                        width: parent.width; height: 141 * g.s; radius: 14 * g.s; color: "transparent"
                        border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.3)
                        Column {
                            anchors.centerIn: parent; spacing: 10 * g.s
                            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: "plus"; font.pixelSize: 30 * g.s }
                            Rectangle {
                                width: 200 * g.s; height: 30 * g.s; radius: 8 * g.s; color: Qt.rgba(1, 1, 1, 0.1)
                                TextInput {
                                    id: pname
                                    anchors.fill: parent; anchors.margins: 7 * g.s; clip: true; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * g.s
                                    onAccepted: { Widgets.savePreset(text); text = "" }
                                    Text { visible: !pname.text; text: "Name, then Enter"; color: Theme.dim; font: pname.font }
                                }
                            }
                        }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Save this desktop"; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * g.s }
                }
            }
        }
            // colours: from the wallpaper, or one of the themes
        RowLayout {
            visible: g.tab === "Colours"
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 14 * g.s
            WallPalette { id: pal }
            Repeater {
                model: [{ name: "From wallpaper", cols: pal.colors.length ? pal.colors : ["#555"], accent: pal.colors.length ? Qt.lighter(pal.colors[0], 1.6).toString() : "", strength: 0.55, wall: true }].concat(Widgets.themes)
                Item {
                    id: tc
                    required property var modelData
                    Layout.preferredWidth: 112 * g.s; Layout.fillHeight: true
                    Rectangle {
                        id: chip
                        width: parent.width; height: 120 * g.s; radius: 16 * g.s; clip: true
                        color: Qt.rgba(1, 1, 1, th.hovered ? 0.14 : 0.07); border.width: 1; border.color: Theme.line
                        Grid {
                            anchors.centerIn: parent; columns: 3; spacing: 6 * g.s
                            Repeater {
                                model: 6
                                Rectangle {
                                    required property int index
                                    readonly property string c: tc.modelData.cols[index % tc.modelData.cols.length]
                                    width: 30 * g.s; height: 30 * g.s; radius: 8 * g.s
                                    color: c ? Qt.rgba(Qt.color(c).r, Qt.color(c).g, Qt.color(c).b, Math.max(0.25, tc.modelData.strength + 0.25)) : Qt.rgba(1, 1, 1, 0.12)
                                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                                }
                            }
                        }
                        Rectangle { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 8 * g.s; width: 14 * g.s; height: width; radius: width / 2; color: tc.modelData.accent || Theme.accent; visible: !!tc.modelData.accent }
                        HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Widgets.applyTheme(tc.modelData) }
                    }
                    Text { anchors.top: chip.bottom; anchors.topMargin: 8 * g.s; anchors.horizontalCenter: parent.horizontalCenter; text: tc.modelData.name; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 * g.s }
                }
            }
            Item { Layout.fillWidth: true }
        }
}
}
