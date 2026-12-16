import QtQuick

// One thing in the PulseBar: grows when the pointer comes near (magnification), name above it on hover
Item {
    id: b
    property real u: 52                 // base size
    property real mouseX: -9999         // pointer x in the bar's row (set by PulseBar)
    property bool magnify: true
    property string tip: ""
    property real bounce: 0
    signal clicked()
    signal rightClicked(real x, real y)   // where, in this item
    signal middleClicked()
    // how close the pointer is (0..1). Worked out when the pointer moves, not as a binding: the item's width
    // depends on it and its x on its neighbours' widths, which as a binding looped (QML "binding loop" warnings)
    property real near: 0
    function measure() { near = magnify && mouseX > -9000 ? Math.max(0, 1 - Math.abs(mouseX - (x + width / 2)) / (u * 2.4)) : 0 }
    onMouseXChanged: measure()
    onMagnifyChanged: measure()
    readonly property real zoom: 1 + 0.55 * near * near
    default property alias content: holder.data
    property real baseW: u              // width without magnification
    implicitWidth: baseW + u * 0.5 * near * near; implicitHeight: u
    Item {
        id: holder
        width: b.baseW; height: b.u
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: b.bounce
        scale: b.zoom * (tap.pressed ? 0.9 : 1); transformOrigin: Item.Bottom
        Behavior on scale { NumberAnimation { duration: 90 } }
    }
    Rectangle {   // the name
        visible: hov.hovered && b.tip !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: -b.u * b.zoom + b.u - 40 * (b.u / 52)
        width: tipText.implicitWidth + 20; height: 28; radius: 9
        color: Qt.rgba(0.1, 0.1, 0.1, 0.88); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
        Text { id: tipText; anchors.centerIn: parent; text: b.tip; color: Theme.text; font.family: Theme.ui; font.pixelSize: 13 }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    // ReleaseWithinBounds: a click still counts if the pointer moved a little or the button was held a while
    // (the magnifying dock moves under the pointer, and clicks on Downloads/Trash got lost)
    TapHandler { id: tap; acceptedButtons: Qt.LeftButton; gesturePolicy: TapHandler.ReleaseWithinBounds; longPressThreshold: 0; onTapped: b.clicked() }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: (p, button) => b.rightClicked(p.position.x, p.position.y) }
    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: b.middleClicked() }
    SequentialAnimation {
        id: hop
        loops: Prefs.mac ? 3 : 1   // macOS: the icon keeps bouncing while the app starts
        NumberAnimation { target: b; property: "bounce"; to: b.u * 0.45; duration: 220; easing.type: Easing.OutQuad }
        NumberAnimation { target: b; property: "bounce"; to: 0; duration: 260; easing.type: Easing.OutBounce }
    }
    function hopOnce() { hop.restart() }
}
