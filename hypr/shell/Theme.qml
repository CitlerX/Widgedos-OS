pragma Singleton
import QtQuick
import Quickshell

// Widgdows OS look (redesign/design-direction.md): one quiet glass, one hairline, one motion.
// Dark or light follows Settings > Appearance; colour comes from the wallpaper, the icons and the accent.
Singleton {
    readonly property bool dark: Prefs.darkMode
    // text and lines: white on dark, black on light
    function a(c, alpha) { return Qt.rgba(c.r, c.g, c.b, alpha) }
    function fg(a) { return dark ? Qt.rgba(1, 1, 1, a) : Qt.rgba(0, 0, 0, a) }
    readonly property color glass: Prefs.reduceTransparency ? glassSolid : dark ? Qt.rgba(0.118, 0.118, 0.125, 0.62) : Qt.rgba(0.965, 0.965, 0.973, 0.68)
    readonly property color glassSolid: dark ? "#2a2a2c" : "#f2f2f4"
    readonly property color window: dark ? "#1e1e20" : "#ffffff"
    readonly property color sidebar: dark ? "#29292c" : "#f0f0f3"
    readonly property color tile: fg(dark ? 0.07 : 0.045)       // a group or tile inside a window or popover
    readonly property color hover: fg(dark ? 0.09 : 0.06)
    readonly property color text: fg(dark ? 0.92 : 0.86)
    readonly property color dim: fg(dark ? 0.60 : 0.55)
    readonly property color faint: fg(dark ? 0.36 : 0.32)
    readonly property color line: fg(dark ? 0.10 : 0.10)        // separators
    readonly property color hairline: dark ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0, 0, 0, 0.16)   // just outside glass
    readonly property color edge: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.7)        // just inside glass
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.28)
    readonly property color good: dark ? "#30d158" : "#28a745"
    readonly property color warn: dark ? "#ff9f0a" : "#e08600"
    readonly property color bad: dark ? "#ff453a" : "#e0342b"
    readonly property color card: glass
    readonly property color cardHi: hover
    readonly property color on: text
    readonly property color ink: "#0c0c0c"
    readonly property color accent: Prefs.accent
    // accent choices (Settings > Appearance); the old colour themes live on as these
    readonly property var accents: [["Blue", "#0a84ff"], ["Graphite", "#8e8e93"], ["Burgundy", "#c4314b"], ["Green", "#30d158"], ["Orange", "#ff9f0a"], ["Purple", "#bf5af2"]]
    readonly property color glassHue: "transparent"
    // corners: an inner corner is the outer one minus the padding
    readonly property int barH: 28          // menu bar height
    readonly property var r: ({ menu: 12, row: 7, popover: 20, tile: 14, window: 14, dock: 22, widget: 22, button: 8 })
    // one motion: a spring without overshoot (mass 1, stiffness 440, damping 42) settles in about 300 ms;
    // OutCubic over 300 ms follows it closely. Reduce motion: fades only, quicker.
    readonly property int dur: Prefs.reduceMotion ? 160 : 300
    readonly property int ease: Easing.OutCubic
    readonly property int fast: 90          // hover and press colour
    readonly property int menuOut: 140      // a menu closing (it opens on the next frame)
    readonly property int popOut: 160       // a popover closing: a fade, no scale
    readonly property string dots: "Doto"
    readonly property string ui: "Inter"
    readonly property string icons: "Symbols Nerd Font"

    // Material Design icon code points (in Symbols Nerd Font)
    readonly property var ic: ({
        apps: 0xF003B, terminal: 0xF018D, folder: 0xF024B, firefox: 0xF0239, spotify: 0xF04C7,
        code: 0xF0A1E, cog: 0xF0493, wifi: 0xF05A9, wifiOff: 0xF05AA, bluetooth: 0xF00AF,
        bluetoothOff: 0xF00B2, sun: 0xF05A8, headphones: 0xF02CB, play: 0xF040A, pause: 0xF03E4,
        next: 0xF04AD, prev: 0xF04AE, music: 0xF075A, lock: 0xF033E, logout: 0xF0343,
        restart: 0xF0709, power: 0xF0425, search: 0xF0349, volume: 0xF057E, monitor: 0xF0379,
        palette: 0xF03D8, image: 0xF02E9, steam: 0xF04D3, discord: 0xF066F, keyboard: 0xF030C, battery: 0xF0079, dock: 0xF10A9, info: 0xF02FD, update: 0xF06B0, account: 0xF0009, lockFill: 0xF033E, check: 0xF012C, chevronL: 0xF0141, chevronR: 0xF0142, signal: 0xF08BE, moon: 0xF0594, speaker: 0xF04C3, mic: 0xF036C, close: 0xF0156,
        wifi1: 0xF091F, wifi2: 0xF0922, wifi3: 0xF0925, wifi4: 0xF0928, ethernet: 0xF0E73, wifiLock: 0xF092C, cmd: 0xF0633, dashboard: 0xF0A07, user: 0xF0004,
        bell: 0xF009A, bellOff: 0xF009B, timer: 0xF051B, darkMode: 0xF050E, controls: 0xF1542, grid: 0xF11D9,
        calendar: 0xF0E17, clockO: 0xF0150, chip: 0xF061A, memory: 0xF035B, charging: 0xF0084, photos: 0xF02F9,
        notes: 0xF11D7, pencil: 0xF03EB, plus: 0xF0415, trash: 0xF01B4, minus: 0xF0374, minimize: 0xF05B0,
        back: 0xF004D, brightness: 0xF00DF, mute: 0xF0581, airplane: 0xF001D, download: 0xF01DA, shield: 0xF0565,
        translate: 0xF05CA, star: 0xF04CE, folderO: 0xF0256, games: 0xF0297, web: 0xF059F, dev: 0xF0169,
        media: 0xF0333, office: 0xF09EE, tools: 0xF1064, graphics: 0xF0E0C, btAudio: 0xF0970, album: 0xF0025,
        calc: 0xF00EC, stop: 0xF04DB, widgets: 0xF072C, move: 0xF01BE, sleep: 0xF04B2, disk: 0xF02CA, gauge: 0xF04C5,
        sunny: 0xF0599, night: 0xF0594, partly: 0xF0595, partlyNight: 0xF0F31, cloudy: 0xF0590, fog: 0xF0591, rain: 0xF0597,
        pouring: 0xF0596, snow: 0xF0598, storm: 0xF0593, arrow: 0xF0390, trashO: 0xF0A7A, downloads: 0xF024D,
        sleepMode: 0xF0904, about: 0xF02FD, fullscreen: 0xF0293,
        pin: 0xF0403, pinOff: 0xF0404, store: 0xF049A, openNew: 0xF03CC
    })
    // Orchard: coloured glass for the desktop widgets
    readonly property var hues: ({
        music: "#ff5e3a", calendar: "#ff375f", battery: "#30d158", system: "#5e5ce6",
        clock: "#0a84ff", photos: "#64d2ff", notes: "#ffd60a", weather: "#40c8e0", timer: "#ff9f0a"
    })
    // per-widget style (the widget editor): colours, fonts
    readonly property var swatches: ["", "#0a84ff", "#5e5ce6", "#bf5af2", "#ff375f", "#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#64d2ff", "#8e8e93", "#1c1c1e", "#ffffff"]
    readonly property var fonts: ({ inter: "Inter", doto: "Doto", serif: "Noto Serif", mono: "Noto Sans Mono" })
    function fontOf(k) { return fonts[k] || ui }
    // the colour a widget's glass gets: its own pick, else its default, with the chosen strength
    function styleHue(item, def) {
        const st = item && item.strength !== undefined ? item.strength : -1;
        if (item && item.hue) { const c = Qt.color(item.hue); return Qt.rgba(c.r, c.g, c.b, st >= 0 ? st : 0.45) }
        if (st >= 0) { const d = Qt.color(def); return Qt.rgba(d.r, d.g, d.b, d.a > 0 ? st : 0) }
        return def;
    }
    // text colour on a widget: its own ink, else what a finish needs (dark on metal, green on CRT), else `def`
    function inkOf(item, def) { return item && item.ink ? item.ink : ({ metal: "#1c1f24", crt: "#7dff9a", grid: "#d6e8ff" })[item && item.fin] || def }
    function hue(name, strength) { const c = Qt.color(hues[name] || "#8e8e93"); return Qt.rgba(c.r, c.g, c.b, strength === undefined ? 0.42 : strength) }
    function icon(name) { return String.fromCodePoint(ic[name]) }
}
