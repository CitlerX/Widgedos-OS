import QtQuick
import QtQuick.Layouts

// Weather, laid out like the small macOS widget: city, big temperature, sky, today's high and low
Item {
    id: w
    property real s: 1
    property Item glass: null
    property var item: ({})
    readonly property color fg: Theme.inkOf(item, "white")
    readonly property string ui: Theme.fontOf(item ? item.font : "")
    implicitWidth: 170 * s; implicitHeight: 170 * s
    // a sky that follows the weather: blue by day, deep blue at night, grey when it's grey
    Rectangle {   // the editor's colour or a finish that brings its own background takes the sky's place
        visible: !(w.item && (w.item.hue || ["neu", "metal", "neon", "crt", "aurora", "grid", "carbon", "outline"].indexOf(w.item.fin) >= 0))
        anchors.fill: parent; radius: (w.item && w.item.radius !== undefined ? w.item.radius : 30) * w.s
        gradient: Gradient {
            GradientStop { position: 0; color: !Weather.day ? "#1c2a4a" : Weather.code >= 3 ? "#7d8a99" : "#3b8de0" }
            GradientStop { position: 1; color: !Weather.day ? "#0b1226" : Weather.code >= 3 ? "#4f5b69" : "#7cc0f5" }
        }
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 14 * w.s; spacing: 0
        RowLayout {
            spacing: 4 * w.s
            Text { text: Weather.city || "Weather"; color: w.fg; font.family: w.ui; font.pixelSize: 14 * w.s; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.maximumWidth: 120 * w.s }
            Glyph { visible: !Prefs.weatherCity; name: "arrow"; color: w.fg; font.pixelSize: 11 * w.s }
        }
        Text { text: Weather.ok ? Weather.temp + "°" : "--°"; color: w.fg; font.family: w.ui; font.pixelSize: 44 * w.s; font.weight: Font.Light }
        Item { Layout.fillHeight: true }
        Glyph { name: Weather.icon; color: Weather.day && Weather.code <= 2 ? "#ffd60a" : "white"; font.pixelSize: 20 * w.s }
        Text { text: Weather.ok ? Weather.condition : "Looking up…"; color: w.fg; font.family: w.ui; font.pixelSize: 12.5 * w.s; font.weight: Font.DemiBold }
        Text { visible: Weather.ok; text: "H:" + Weather.high + "°  L:" + Weather.low + "°"; color: w.fg; opacity: 0.85; font.family: w.ui; font.pixelSize: 12 * w.s }
    }
}
