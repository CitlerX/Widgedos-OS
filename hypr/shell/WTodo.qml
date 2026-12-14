import QtQuick
import QtQuick.Layouts

// To-do list: tick things off, type to add (saved with the layout)
Card {
    id: w
    implicitWidth: 300 * s; implicitHeight: 240 * s
    hue: Theme.hue("system", 0.30); pad: 18
    readonly property var todos: item.todos || []
    function put(list) { Widgets.setStyle(item.id, "todos", list) }
    ColumnLayout {
        anchors.fill: parent; spacing: 6 * w.s
        Text { text: "To do"; color: "#64d2ff"; font.family: w.ui; font.pixelSize: 17 * w.s; font.weight: Font.Bold }
        Repeater {
            model: w.todos.slice(0, 6)
            RowLayout {
                required property var modelData
                required property int index
                spacing: 8 * w.s
                Rectangle {
                    width: 18 * w.s; height: width; radius: width / 2
                    color: modelData.done ? Theme.accent : "transparent"; border.width: 1.5 * w.s; border.color: modelData.done ? Theme.accent : Theme.dim
                    Glyph { anchors.centerIn: parent; visible: modelData.done; name: "check"; font.pixelSize: 13 * w.s }
                    TapHandler { onTapped: w.put(w.todos.map((t, i) => i === index ? { text: t.text, done: !t.done } : t)) }
                }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.text; color: modelData.done ? Theme.dim : Theme.text; font.strikeout: modelData.done; font.family: w.ui; font.pixelSize: 14 * w.s }
                Glyph { name: "close"; font.pixelSize: 13 * w.s; color: Theme.dim; opacity: 0.6; TapHandler { onTapped: w.put(w.todos.filter((t, i) => i !== index)) } }
            }
        }
        Item { Layout.fillHeight: true }
        TextInput {
            id: add
            Layout.fillWidth: true; color: Theme.text; font.family: w.ui; font.pixelSize: 14 * w.s; clip: true
            selectByMouse: true; selectionColor: Theme.accent
            onAccepted: { if (text.trim()) w.put(w.todos.concat([{ text: text.trim(), done: false }])); text = "" }
            Text { visible: !add.text && !add.activeFocus; text: "+ Add a to-do"; color: Theme.dim; font: add.font }
        }
    }
}
