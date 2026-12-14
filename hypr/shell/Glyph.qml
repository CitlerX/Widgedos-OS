import QtQuick

// An icon from the Symbols Nerd Font
Text {
    property string name: "apps"
    text: Theme.icon(name)
    font.family: Theme.icons
    color: Theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
