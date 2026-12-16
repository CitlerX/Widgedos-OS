// Widgdows OS login screen: a Quickshell greeter for greetd, run full screen by cage (widgdows-greeter).
// Wallpaper, the time, the user's picture and name, a password field, and Sleep / Restart / Shut Down, like macOS.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

ShellRoot {
    settings.watchFiles: false
    readonly property string rt: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    // people who can log in: uid 1000..59999 with a real shell
    property var users: []
    property int pick: 0
    readonly property var user: users.length ? users[Math.min(pick, users.length - 1)] : null
    FileView {
        path: "/etc/passwd"
        onLoaded: {
            users = text().split("\n").map(l => l.split(":")).filter(f => f.length >= 7 && +f[2] >= 1000 && +f[2] < 60000 && !/(nologin|false)$/.test(f[6]))
                .map(f => ({ login: f[0], name: (f[4] || "").split(",")[0] || f[0] }));
        }
    }

    // widgdows-greeter waits for this file: it means the screen came up (otherwise it falls back to a text login)
    Process { running: true; command: ["touch", rt + "/widgdows-greeter-up"] }
    // ...and this one tells it the session was started on purpose
    Process { id: launched; command: ["touch", rt + "/widgdows-greeter-launched"]; onExited: Greetd.launch(["widgdows-session"]) }

    property string status: ""
    property bool busy: false
    function login() {
        if (!user || busy) return;
        if (!Greetd.available) { status = "The login service is not running"; return }
        busy = true; status = "";
        Greetd.createSession(user.login);
    }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(pw.text);
            else if (error) status = message;
        }
        function onAuthFailure(message) {
            busy = false; status = "Wrong password"; pw.text = ""; shake.restart();
        }
        function onError(error) { busy = false; if (status !== "Wrong password") status = String(error) }   // greetd closes after a failure
        function onReadyToLaunch() { launched.running = true }
    }

    FloatingWindow {
        id: win
        color: "black"
        visible: true
        readonly property real s: Math.max(0.6, height / 1080)

        Image {
            anchors.fill: parent
            source: "file:///usr/share/widgdows/wallpapers/photos/lake-sherburne.jpg"
            fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 1920
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }

        SystemClock { id: clk; precision: SystemClock.Minutes }
        Column {   // the date and a big clock at the top, like the macOS lock screen
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.09
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clk.date, "dddd d MMMM"); color: Qt.rgba(1, 1, 1, 0.85); font.family: "Inter"; font.pixelSize: 26 * win.s; font.weight: Font.DemiBold }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clk.date, "HH:mm"); color: Qt.rgba(1, 1, 1, 0.92); font.family: "Inter"; font.pixelSize: 132 * win.s; font.weight: Font.Bold }
        }

        Column {   // the user
            id: who
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.62
            spacing: 14 * win.s
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 22 * win.s
                Text { visible: users.length > 1; anchors.verticalCenter: parent.verticalCenter; text: "‹"; color: "white"; font.pixelSize: 40 * win.s
                    MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { pick = (pick + users.length - 1) % users.length; pw.text = ""; status = "" } } }
                Rectangle {
                    width: 96 * win.s; height: width; radius: width / 2
                    gradient: Gradient { GradientStop { position: 0; color: "#a1a1a6" } GradientStop { position: 1; color: "#6e6e73" } }
                    border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.5)
                    Text { anchors.centerIn: parent; text: user ? user.name.charAt(0).toUpperCase() : ""; color: "white"; font.family: "Inter"; font.pixelSize: 44 * win.s; font.weight: Font.DemiBold }
                }
                Text { visible: users.length > 1; anchors.verticalCenter: parent.verticalCenter; text: "›"; color: "white"; font.pixelSize: 40 * win.s
                    MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { pick = (pick + 1) % users.length; pw.text = ""; status = "" } } }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: user ? user.name : "No users"; color: "white"; font.family: "Inter"; font.pixelSize: 20 * win.s; font.weight: Font.DemiBold }
            Rectangle {   // the password field, a pill with an arrow
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                width: 240 * win.s; height: 36 * win.s; radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.22); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
                SequentialAnimation on anchors.horizontalCenterOffset {
                    id: shake; running: false
                    NumberAnimation { to: -14; duration: 50 } NumberAnimation { to: 14; duration: 70 }
                    NumberAnimation { to: -10; duration: 70 } NumberAnimation { to: 6; duration: 60 } NumberAnimation { to: 0; duration: 50 }
                }
                TextInput {
                    id: pw
                    anchors { left: parent.left; right: go.left; verticalCenter: parent.verticalCenter; leftMargin: 16 * win.s; rightMargin: 6 * win.s }
                    echoMode: TextInput.Password; passwordCharacter: "●"
                    color: "white"; font.family: "Inter"; font.pixelSize: 15 * win.s
                    focus: true; enabled: !busy; clip: true
                    onAccepted: login()
                    Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: "Enter Password"; color: Qt.rgba(1, 1, 1, 0.6); font: pw.font }
                }
                Rectangle {
                    id: go
                    anchors { right: parent.right; rightMargin: 4 * win.s; verticalCenter: parent.verticalCenter }
                    width: 28 * win.s; height: width; radius: width / 2
                    visible: pw.text.length > 0 || busy
                    color: Qt.rgba(1, 1, 1, busy ? 0.15 : 0.3)
                    Text { anchors.centerIn: parent; text: busy ? "…" : "→"; color: "white"; font.pixelSize: 16 * win.s; font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; onClicked: login() }
                }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: status; visible: status !== ""; color: "#ffd0cc"; font.family: "Inter"; font.pixelSize: 14 * win.s }
        }

        Row {   // Sleep, Restart, Shut Down
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 48 * win.s
            spacing: 56 * win.s
            Repeater {
                model: [["⏾", "Sleep", "systemctl suspend"], ["↻", "Restart", "systemctl reboot"], ["⏻", "Shut Down", "systemctl poweroff"]]
                Column {
                    required property var modelData
                    spacing: 8 * win.s
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 44 * win.s; height: width; radius: width / 2
                        color: ma.containsMouse ? Qt.rgba(1, 1, 1, 0.32) : Qt.rgba(1, 1, 1, 0.18)
                        Text { anchors.centerIn: parent; text: modelData[0]; color: "white"; font.pixelSize: 20 * win.s }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(["sh", "-c", modelData[2]]) }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; color: Qt.rgba(1, 1, 1, 0.85); font.family: "Inter"; font.pixelSize: 13 * win.s }
                }
            }
        }
    }
}
