-- Widgdows OS (Orchard desktop): Hyprland settings (Hyprland 0.55+ Lua config).
-- Your own ~/.config/hypr/hyprland.lua loads this file first; put your changes after that line.
local W  = "/usr/share/widgdows"
local qs = "qs -p " .. W .. "/shell"

-- In a virtual machine (VirtualBox, VMware, QEMU...) the 3D driver can't serve Qt and GTK apps, which then show
-- nothing; there apps draw with the processor instead. Hyprland itself keeps using the 3D driver.
-- (io.popen: os.execute always reports failure inside Hyprland, so the VM fixes never applied)
local virt = io.popen("systemd-detect-virt --vm 2>/dev/null")
local vm = virt and (virt:read("*l") or "none") ~= "none" or false
if virt then virt:close() end
-- scale 1 in a VM: its virtual screen reports a made-up size, and "auto" picked 2x there (a 1280x800 window
-- became 640x400, so menus and System Settings did not fit)
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = vm and 1 or "auto" })
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland")
-- the shell's icon theme: without one, system icons (the installer, network settings) showed as pink/black squares
hl.env("QS_ICON_THEME", "Adwaita")
if vm then
    hl.env("LIBGL_ALWAYS_SOFTWARE", "1")
    -- X11 apps (Spotify, Steam) crashed Xwayland's 3D path in VMware and could freeze the desktop
    hl.env("XWAYLAND_NO_GLAMOR", "1")
end

-- a new window always gets the keyboard (on an empty desktop the shell's desktop layer kept it)
hl.on("window.open", function(w)
    local sel = "address:" .. w.address
    -- a floating window (Settings, Store) always stays above tiled ones, so a new tiled window
    -- (Super+Enter terminal) would open hidden behind it: float that one too, centred, like macOS
    if not w.floating and w.workspace and #hl.get_windows({ workspace = w.workspace, floating = true }) > 0 then
        hl.dispatch(hl.dsp.window.float({ action = "on", window = sel }))
        hl.dispatch(hl.dsp.window.center({ window = sel }))
    end
    hl.dispatch(hl.dsp.focus({ window = sel }))
end)

hl.on("hyprland.start", function()
    hl.exec_cmd("widgdows-shell-start")   -- the shell, restarted if it stops (and its log shown if it can't start)
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("hypridle -c " .. W .. "/hypridle.conf")   -- locks before sleep
    -- the shell shows notifications itself (Pulse Island + Controls), so no separate notification daemon
    -- in a VM the graphics library logs an error every frame (~1 MB a minute, kept in RAM): keep the log under 20 MB
    if vm then hl.exec_cmd([[while sleep 300; do for f in "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log; do [ "$(stat -c %s "$f")" -gt 20000000 ] && : > "$f"; done; done]]) end
end)

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 16,
        border_size = 1,
        col = { active_border = "rgba(ffffff55)", inactive_border = "rgba(ffffff14)" },
        layout = "dwindle",
    },
    decoration = {
        rounding = 20,
        rounding_power = 2.4,
        active_opacity = 1.0,
        inactive_opacity = 0.97,
        shadow = { enabled = true, range = 28, render_power = 3, color = 0x99000000 },
        blur = { enabled = true, size = 9, passes = 4, vibrancy = 0.25, contrast = 1.05, brightness = 0.9, noise = 0.015, popups = true },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
    input = {
        kb_layout = "dk,us",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        touchpad = { natural_scroll = true },
    },
})

-- Orchard window animations: windows spring open and shrink away, everything moves with one soft spring.
-- (Minimize is drawn by the shell: the window flows into its place in the PulseBar.)
hl.curve("glide",  { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("snappy", { type = "bezier", points = { {0.32, 0.72}, {0, 1} } })
hl.curve("away",   { type = "bezier", points = { {0.55, 0}, {1, 0.45} } })
hl.curve("soft",   { type = "spring", mass = 1, stiffness = 220, damping = 24 })
hl.curve("bouncy", { type = "spring", mass = 1, stiffness = 260, damping = 19 })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 4,   spring = "bouncy", style = "popin 82%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2.5, bezier = "away",   style = "popin 86%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4,   spring = "soft" })
hl.animation({ leaf = "fadeIn",      enabled = true, speed = 2.5, bezier = "glide" })
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 2,   bezier = "away" })
hl.animation({ leaf = "fadeSwitch",  enabled = true, speed = 3,   bezier = "glide" })
hl.animation({ leaf = "border",      enabled = true, speed = 4,   bezier = "glide" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 3,   bezier = "snappy", style = "slide" })
hl.animation({ leaf = "layersOut",   enabled = true, speed = 2,   bezier = "away",   style = "fade" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 4.5, bezier = "snappy", style = "slidefade 18%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "snappy", style = "slidefadevert 30%" })

-- Liquid Glass everywhere (System Settings > Appearance, saved in the shell's settings.json):
-- app windows turn see-through and the blur above frosts what is behind them
local pf = io.open((os.getenv("HOME") or "") .. "/.config/widgdows/settings.json")
local glassAll = false
if pf then glassAll = (pf:read("*a") or ""):find('"liquidGlass"%s*:%s*true') ~= nil; pf:close() end
if glassAll then
    -- a lens rather than plain blur (tried in VMware: plain opacity made dark windows look black)
    hl.config({ decoration = { active_opacity = 0.88, inactive_opacity = 0.82, blur = { variant = "acrylic", brightness = 1.1, vibrancy = 0.4,
        acrylic = { clarity = 0.03, refraction = 40, bulb = 40 } } } })
    -- these make their own background see-through (kitty, GTK 4 apps through gtk.css, the shell's windows):
    -- whole-window opacity on top would only fade their text
    hl.window_rule({ match = { class = "^(kitty|org.gnome.*|org.quickshell)$" }, opacity = "1 override 1 override" })
end

-- liquid glass: Hyprland blurs what is behind the PulseBar, Grove and Controls (only where they draw something:
-- their full-screen click-catchers are fully transparent, so the rest of the screen stays sharp)
-- (desktop widgets bend the wallpaper themselves; with a Wallpaper Engine wallpaper Hyprland blurs behind them too)
hl.layer_rule({ match = { namespace = "^widgdows-(pulsebar|menubar|grove|controls|board|desktop)$" }, blur = true, ignore_alpha = 0.01 })
-- these animate themselves; the island, the minimize effect and the desktop should not slide around
hl.layer_rule({ match = { namespace = "^widgdows-(grove|controls|board|appmenu|island|fx|desktop)$" }, no_anim = true })

-- apps don't maximize themselves: kitty remembered the "maximized" state Hyprland reports for tiled windows and
-- opened maximized over everything from its second start (the green button uses a dispatcher and still works)
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- System Settings opens as a centred floating window
-- (its size comes from the window itself, which fits it to the screen)
hl.window_rule({ match = { class = "^org.quickshell$", title = "^(System Settings|Widgdows Store)$" }, float = true, center = true })
-- ...and so do the tools it opens, or they would open behind it (a floating window stays above tiled ones)
hl.window_rule({ match = { class = "^(nwg-look|nwg-displays|nm-connection-editor|org.pulseaudio.pavucontrol|blueman-manager)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^kitty$", title = "^Software Update$" }, float = true, center = true })

-- macOS traffic lights on every window: the hyprbars plugin, built for this Hyprland version
-- (packaged by Widgdows OS; after a Hyprland update widgdows-titlebars-build makes a new one in your home folder)
do
    local hv, home = hl.version(), os.getenv("HOME") or ""
    local function exists(p) local f = io.open(p, "r"); if f then f:close() return true end return false end
    local so
    for _, p in ipairs({ "/usr/lib/widgdows/hyprbars/" .. hv .. "/hyprbars.so", home .. "/.local/share/widgdows/hyprbars/" .. hv .. "/hyprbars.so" }) do
        if not so and exists(p) then so = p end
    end
    if so then hl.plugin.load(so)
    else hl.on("hyprland.start", function() hl.exec_cmd("widgdows-titlebars-build") end) end
end
hl.on("config.reloaded", function()
    if not (hl.plugin and hl.plugin.hyprbars) then return end
    hl.config({ plugin = { hyprbars = {
        bar_height = 30,
        bar_color = glassAll and "rgba(26262899)" or "rgba(262628f0)",
        ["col.text"] = "rgba(ffffffc8)",
        bar_text_size = 11,
        bar_text_font = "Inter",
        bar_text_align = "center",
        bar_buttons_alignment = "left",
        bar_blur = true,
        bar_part_of_window = true,
        bar_precedence_over_border = true,
        bar_padding = 13,
        bar_button_padding = 8,
        icon_on_hover = true,
        inactive_button_color = "rgba(58585cff)",
        on_double_click = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = 1 })'",
    } } })
    -- close, minimize (into the dock), maximize: left to right like macOS (F11 or Super+F is full screen;
    -- the green button used to be full screen too, which hid the dock and lights with no way back by mouse)
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(ff5f57ff)", fg_color = "rgba(4d0000b0)", size = 13, icon = "×", action = "hyprctl dispatch 'hl.dsp.window.close()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(febc2eff)", fg_color = "rgba(5a3a00b0)", size = 13, icon = "−", action = qs .. " ipc call windows minimize" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(28c840ff)", fg_color = "rgba(00440cb0)", size = 13, icon = "+", action = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = 1 })'" })
    -- System Settings draws its own traffic lights in its sidebar
    hl.window_rule({ match = { class = "^org.quickshell$" }, ["hyprbars:no_bar"] = "true" })
end)

-- keys
local mod = "SUPER"
hl.bind(mod .. " + SUPER_L", hl.dsp.exec_cmd(qs .. " ipc call launcher toggle"), { release = true })  -- tap Super: apps
hl.bind(mod .. " + SPACE",   hl.dsp.exec_cmd(qs .. " ipc call launcher toggle"))
hl.bind(mod .. " + I",       hl.dsp.exec_cmd(qs .. " ipc call settings toggle"))
hl.bind(mod .. " + A",       hl.dsp.exec_cmd(qs .. " ipc call controls toggle"))
hl.bind(mod .. " + W",       hl.dsp.exec_cmd(qs .. " ipc call widgets board"))   -- the Widgets panel, like Windows
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd(qs .. " ipc call widgets edit"))  -- edit the desktop widgets
hl.bind(mod .. " + M",       hl.dsp.exec_cmd(qs .. " ipc call windows minimize"))
hl.bind(mod .. " + SHIFT + M", hl.dsp.exec_cmd(qs .. " ipc call windows restoreLast"))
hl.bind(mod .. " + RETURN",  hl.dsp.exec_cmd("kitty"))
hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd("foot"))  -- a simple terminal that needs no 3D; also works where the Super key is taken (in a VM window on Windows)
hl.bind(mod .. " + E",       hl.dsp.exec_cmd("nautilus"))
hl.bind(mod .. " + B",       hl.dsp.exec_cmd("firefox"))
hl.bind(mod .. " + Q",       hl.dsp.window.close())
hl.bind(mod .. " + F",       hl.dsp.window.fullscreen())
hl.bind("F11",               hl.dsp.window.fullscreen())   -- like Windows and browsers
hl.bind(mod .. " + V",       hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + L",       hl.dsp.exec_cmd("widgdows-lock"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
hl.bind("Print",             hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"))
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,             hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i,     hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -c backlight set 5%+"),                          { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -c backlight set 5%-"),                          { locked = true, repeating = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
