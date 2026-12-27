import QtQuick

// A sticky note (saved with the widget layout)
Card {
    id: w
    implicitWidth: 300 * s; implicitHeight: 240 * s
    hue: Theme.hue("notes", 0.38); pad: 18
    Text { id: head; text: "Notes"; color: "#ffd60a"; font.family: w.ui; font.pixelSize: 17 * w.s; font.weight: Font.Bold }
    Flickable {
        anchors.top: head.bottom; anchors.topMargin: 8 * w.s; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        contentHeight: edit.implicitHeight; clip: true
        TextEdit {
            id: edit
            width: parent.width; wrapMode: TextEdit.Wrap
            color: w.fg; font.family: w.ui; font.pixelSize: 16 * w.s
            selectByMouse: true; selectionColor: Theme.accent
            onTextChanged: if (activeFocus) saveLater.restart()
            Text { visible: !edit.text && !edit.activeFocus; text: "Click to write…"; color: Theme.dim; font: edit.font }
        }
    }
    // the note comes with `item`, which is set after the widget is made; never over something being typed
    onItemChanged: if (!edit.activeFocus && !saveLater.running && edit.text !== (item.note || "")) edit.text = item.note || ""
    Timer { id: saveLater; interval: 800; onTriggered: Widgets.setNote(w.item.id, edit.text) }
}
