-- Widgdows OS (Orchard desktop): Hyprland settings (Hyprland 0.55+ Lua config).
-- Your own ~/.config/hypr/hyprland.lua loads this file first; put your changes after that line.
local W  = "/usr/share/widgdows"
local qs = "qs -p " .. W .. "/shell"

-- the keyboard chosen at install, then English (Alt+Shift switches); Danish on the live system
local kb = "dk,us"
local kbp = io.popen([[[ -d /run/archiso ] && exit; k=$(localectl status 2>/dev/null | sed -n 's/.*X11 Layout: *//p' | head -n1)
[ -n "$k" ] || k=$(sed -n 's/^KEYMAP=//p' /etc/vconsole.conf 2>/dev/null | tr -d '"' | cut -d- -f1); k=${k%%,*}
case "$k" in uk) k=gb;; sv) k=se;; esac; [ -n "$k" ] && [ -e "/usr/share/X11/xkb/symbols/$k" ] && echo "$k"]])
if kbp then local k = (kbp:read("*l") or ""):gsub("%s", ""); kbp:close(); if k == "us" then kb = "us" elseif k ~= "" then kb = k .. ",us" end end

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
hl.env("XCURSOR_THEME", "WhiteSur-cursors")   -- macOS-style pointer (widgdows-themes)
hl.env("QT_QPA_PLATFORM", "wayland")
-- the shell's icon theme: without one, system icons (the installer, network settings) showed as pink/black squares
hl.env("QS_ICON_THEME", "WhiteSur-dark")   -- macOS-style icons (widgdows-themes); Adwaita fills the gaps
if vm then
    hl.env("LIBGL_ALWAYS_SOFTWARE", "1")
    -- X11 apps (Spotify, Steam) crashed Xwayland's 3D path in VMware and could freeze the desktop
    hl.env("XWAYLAND_NO_GLAMOR", "1")
end

-- a floating window (Settings, Store) always stays above tiled ones, so a tiled window brought forward would stay
-- hidden behind it: float that one too, centred in the free area like macOS (below the menu bar, its title bar
-- included, never bigger than the free area)
local function floatOver(w)
    if w.floating or not w.workspace or #hl.get_windows({ workspace = w.workspace, floating = true }) == 0 then return end
    local sel = "address:" .. w.address
    hl.dispatch(hl.dsp.window.float({ action = "on", window = sel }))
    local m = w.monitor or hl.get_active_monitor()
    if not m then return end
    local sc, r, g, bar = m.scale or 1, m.reserved, 8, 30   -- gap, and the title bar drawn above the window
    local ax, ay = m.x + r.left + g, m.y + r.top + g
    local aw, ah = m.width / sc - r.left - r.right - 2 * g, m.height / sc - r.top - r.bottom - 2 * g - bar
    local ww, wh = math.min(w.size.x, aw), math.min(w.size.y, ah)
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(ww), y = math.floor(wh), window = sel }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(ax + (aw - ww) / 2), y = math.floor(ay + bar + (ah - wh) / 2), window = sel }))
end
-- a new floating window opens a step right and down from the app's window in front of it, like macOS
-- (the first one is centred by the float rule); back to the top left of the free area when it would not fit
local function cascade(w)
    local prev = hl.get_active_window()
    if not w.floating or not prev or prev.address == w.address or not prev.floating or prev.class ~= w.class
        or not prev.workspace or not w.workspace or prev.workspace.id ~= w.workspace.id then return end
    local m = w.monitor or hl.get_active_monitor()
    if not m then return end
    local sc, r, g, bar, step = m.scale or 1, m.reserved, 8, 30, 26
    local ax, ay = m.x + r.left + g, m.y + r.top + g + bar
    local bx, by = m.x + m.width / sc - r.right - g, m.y + m.height / sc - r.bottom - g
    local x, y = prev.at.x + step, prev.at.y + step
    if x + w.size.x > bx or y + w.size.y > by then x, y = ax, ay end
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y), window = "address:" .. w.address }))
end
-- a new window always gets the keyboard (on an empty desktop the shell's desktop layer kept it)
hl.on("window.open", function(w)
    floatOver(w)
    pcall(cascade, w)
    hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
end)
-- the shell's app switcher and Overview bring a window to the front with this (hyprctl eval)
function widgdows_raise(addr)
    local w = hl.get_window("address:" .. addr)
    if not w then return end
    floatOver(w)
    hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = "address:" .. w.address }))
end

hl.on("hyprland.start", function()
    hl.exec_cmd("widgdows-shell-start")   -- the shell, restarted if it stops (and its log shown if it can't start)
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("hypridle -c " .. W .. "/hypridle.conf")   -- locks before sleep
    -- the shell shows notifications itself (Pulse Island + Controls), so no separate notification daemon
    -- apps started through D-Bus (Quick Look in Files: sushi) need the VM's software rendering too; tested in VMware
    if vm then hl.exec_cmd("dbus-update-activation-environment --systemd LIBGL_ALWAYS_SOFTWARE=1 XWAYLAND_NO_GLAMOR=1") end
    -- in a VM the graphics library logs an error every frame (~1 MB a minute, kept in RAM): keep the log under 20 MB
    if vm then hl.exec_cmd([[while sleep 300; do for f in "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log; do [ "$(stat -c %s "$f")" -gt 20000000 ] && : > "$f"; done; done]]) end
end)

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 16,
        border_size = 1,
        col = { active_border = "rgba(ffffff26)", inactive_border = "rgba(ffffff14)" },
        layout = "dwindle",
    },
    decoration = {
        rounding = 14,
        rounding_power = 2.4,
        active_opacity = 1.0,
        inactive_opacity = 0.97,
        shadow = { enabled = true, range = 48, render_power = 3, color = 0x61000000 },
        blur = { enabled = true, size = 9, passes = 4, vibrancy = 0.25, contrast = 1.05, brightness = 0.9, noise = 0.015, popups = true },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
    input = {
        kb_layout = kb,
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 2,   -- click to focus like macOS; scrolling still reaches the window under the pointer
        touchpad = { natural_scroll = true },
    },
})

-- one motion for the whole system (redesign/design-direction.md): a spring without overshoot, ~300 ms.
-- Windows grow in from a little smaller and fade, close quicker; desktops slide as whole screens.
-- (Minimize is drawn by the shell: the window flows into its place in the dock.)
hl.curve("mac",    { type = "bezier", points = { {0.25, 0.9}, {0.3, 1} } })
hl.curve("macOut", { type = "bezier", points = { {0.4, 0}, {0.9, 0.6} } })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 2.6, bezier = "mac",    style = "popin 92%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 1.8, bezier = "macOut", style = "popin 95%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3,   bezier = "mac" })
hl.animation({ leaf = "fadeIn",      enabled = true, speed = 2.2, bezier = "mac" })
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 1.6, bezier = "macOut" })
hl.animation({ leaf = "fadeSwitch",  enabled = true, speed = 2,   bezier = "mac" })
hl.animation({ leaf = "border",      enabled = true, speed = 2,   bezier = "mac" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 2.2, bezier = "mac",    style = "fade" })
hl.animation({ leaf = "layersOut",   enabled = true, speed = 1.6, bezier = "macOut", style = "fade" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 3.5, bezier = "mac",    style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "mac", style = "slidefadevert 20%" })

-- Liquid Glass everywhere (System Settings > Appearance, saved in the shell's settings.json):
-- app windows turn see-through and the blur above frosts what is behind them
local pf = io.open((os.getenv("HOME") or "") .. "/.config/widgdows/settings.json")
local glassAll, light, still = false, false, false
if pf then
    local txt = pf:read("*a") or ""
    glassAll = txt:find('"liquidGlass"%s*:%s*true') ~= nil
    light = txt:find('"darkMode"%s*:%s*false') ~= nil
    still = txt:find('"reduceMotion"%s*:%s*true') ~= nil
    pf:close()
end
-- windows float freely where they open (no tiling); drag to the screen edges or Super+Ctrl+arrows still tiles them
hl.window_rule({ match = { class = ".*" }, float = true, center = true })
if light then hl.config({ general = { col = { active_border = "rgba(00000029)", inactive_border = "rgba(0000001a)" } } }) end
-- Reduce motion (Settings > Appearance): fades only
if still then
    for _, leaf in ipairs({ "windowsIn", "windowsOut" }) do hl.animation({ leaf = leaf, enabled = true, speed = 2, bezier = "mac", style = "popin 100%" }) end
    hl.animation({ leaf = "windowsMove", enabled = false, speed = 1, bezier = "mac" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "mac", style = "fade" })
end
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
hl.layer_rule({ match = { namespace = "^widgdows-(pulsebar|menubar|grove|controls|notes|island|board|desktop|search|switcher|launchpad|banners)$" }, blur = true, ignore_alpha = 0.01 })
-- these animate themselves; the island, the minimize effect and the desktop should not slide around
hl.layer_rule({ match = { namespace = "^widgdows-(grove|controls|notes|board|appmenu|island|fx|desktop|overview|search|switcher|launchpad|hotcorner|banners)$" }, no_anim = true })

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
        bar_color = light and (glassAll and "rgba(f0f0f399)" or "rgba(f0f0f3f0)") or (glassAll and "rgba(26262899)" or "rgba(262628f0)"),
        ["col.text"] = light and "rgba(000000b0)" or "rgba(ffffffc8)",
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
    -- close, minimize (into the dock), full screen: left to right like macOS (a double click on the title bar fills
    -- the screen between the menu bar and the dock; in full screen, point at the top for the menu bar: Window > Full Screen)
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(ff5f57ff)", fg_color = "rgba(4d0000b0)", size = 13, icon = "×", action = "hyprctl dispatch 'hl.dsp.window.close()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(febc2eff)", fg_color = "rgba(5a3a00b0)", size = 13, icon = "−", action = qs .. " ipc call windows minimize" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(28c840ff)", fg_color = "rgba(00440cb0)", size = 13, icon = "+", action = "hyprctl dispatch 'hl.dsp.window.fullscreen()'" })
    -- System Settings draws its own traffic lights in its sidebar
    hl.window_rule({ match = { class = "^org.quickshell$" }, ["hyprbars:no_bar"] = "true" })
end)

-- keys
local mod = "SUPER"
hl.bind(mod .. " + SUPER_L", hl.dsp.exec_cmd(qs .. " ipc call switcher commit"), { release = true, transparent = true })  -- letting go of Super picks in the app switcher
hl.bind(mod .. " + SUPER_L", hl.dsp.exec_cmd(qs .. " ipc call launcher superUp"), { release = true })  -- tap Super: apps
hl.bind(mod .. " + SPACE",   hl.dsp.exec_cmd(qs .. " ipc call search toggle"))   -- search in the middle of the screen
hl.bind("ALT + SPACE",       hl.dsp.exec_cmd(qs .. " ipc call search toggle"))   -- Alt sits where a Mac keyboard has Cmd
hl.bind(mod .. " + up",      hl.dsp.exec_cmd(qs .. " ipc call overview toggle")) -- every window side by side, desktops on top
hl.bind("F3",                hl.dsp.exec_cmd(qs .. " ipc call overview toggle"))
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
-- macOS screenshots: Super+Shift+3 the whole screen, Super+Shift+4 an area; saved in Pictures/Screenshots
local shot = [[d="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"; mkdir -p "$d"; f="$d/Screenshot $(date '+%Y-%m-%d at %H.%M.%S').png"; ]]
hl.bind(mod .. " + SHIFT + 3", hl.dsp.exec_cmd(shot .. [[grim "$f" && wl-copy < "$f" && notify-send -a Screenshot -i "$f" "Screenshot saved" "${f##*/}"]]))
hl.bind(mod .. " + SHIFT + 4", hl.dsp.exec_cmd(shot .. [[g="$(slurp)" && grim -g "$g" "$f" && wl-copy < "$f" && notify-send -a Screenshot -i "$f" "Screenshot saved" "${f##*/}"]]))
-- Super+Tab: the app switcher (hold Super, Tab moves on, letting go picks; Shift goes back)
hl.bind(mod .. " + TAB",         hl.dsp.exec_cmd(qs .. " ipc call switcher next"))
hl.bind(mod .. " + SHIFT + TAB", hl.dsp.exec_cmd(qs .. " ipc call switcher prev"))
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,             hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + CTRL + " .. i,      hl.dsp.window.move({ workspace = i }))   -- (Super+Shift+3/4 are screenshots, like macOS)
end
-- macOS-style window tiling: drop a window dragged by its title bar on the top edge to fill the screen,
-- on the left or right edge for half the screen, in a corner for a quarter (the title bar plugin calls
-- widgdows_snap() when a drag ends); dragging it away again brings back its old size.
-- Keys: Super+Ctrl+Left/Right halves, Super+Ctrl+Up fill, Super+Ctrl+Down back to the old size.
local unsnapped = {}   -- window address -> { w, h, x, y, floating } before it was snapped
local function place(w, where)
    local sel = "address:" .. w.address
    local m = w.monitor or hl.get_active_monitor()
    if not (m and where) then return end
    if where == "fill" then hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = sel })); return end
    local sc, r = m.scale or 1, m.reserved
    local g, bar = 8, 30   -- gap, and the title bar drawn above the window
    local ax, ay = m.x + r.left + g, m.y + r.top + g
    local aw, ah = m.width / sc - r.left - r.right - 2 * g, m.height / sc - r.top - r.bottom - 2 * g
    local hw, hh = (aw - g) / 2, (ah - g) / 2
    local box = ({
        left = { ax, ay, hw, ah }, right = { ax + hw + g, ay, hw, ah },
        topleft = { ax, ay, hw, hh }, topright = { ax + hw + g, ay, hw, hh },
        bottomleft = { ax, ay + hh + g, hw, hh }, bottomright = { ax + hw + g, ay + hh + g, hw, hh },
    })[where]
    if not box then return end
    if not unsnapped[w.address] then unsnapped[w.address] = { w.size.x, w.size.y, w.at.x, w.at.y, w.floating } end
    if not w.floating then hl.dispatch(hl.dsp.window.float({ action = "on", window = sel })) end
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(box[3]), y = math.floor(box[4] - bar), window = sel }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(box[1]), y = math.floor(box[2] + bar), window = sel }))
end
-- back to the size it had; from the keyboard (moveBack) also to where it was, or back into the tiling
local function restore(w, moveBack)
    local old = w and unsnapped[w.address]
    if not old then return end
    unsnapped[w.address] = nil
    local sel = "address:" .. w.address
    if moveBack and not old[5] then hl.dispatch(hl.dsp.window.float({ action = "off", window = sel })); return end
    hl.dispatch(hl.dsp.window.resize({ x = old[1], y = old[2], window = sel }))
    if moveBack then hl.dispatch(hl.dsp.window.move({ x = old[3], y = old[4], window = sel })) end
end
function widgdows_snap()
    local w, c, m = hl.get_active_window(), hl.get_cursor_pos(), hl.get_monitor_at_cursor()
    if not (w and c and m) then return end
    local sc, e, corner = m.scale or 1, 3, 60
    local x, y = c.x - m.x, c.y - m.y
    local W, H = m.width / sc, m.height / sc
    local left, right, top, bottom = x <= e, x >= W - 1 - e, y <= e, y >= H - 1 - e
    local where
    if (left or x < corner) and (top or y < corner) and (left or top) then where = "topleft"
    elseif (right or x > W - corner) and (top or y < corner) and (right or top) then where = "topright"
    elseif (left or x < corner) and (bottom or y > H - corner) and (left or bottom) then where = "bottomleft"
    elseif (right or x > W - corner) and (bottom or y > H - corner) and (right or bottom) then where = "bottomright"
    elseif top then where = "fill"
    elseif left then where = "left"
    elseif right then where = "right" end
    if where then place(w, where) elseif w.floating then restore(w) end
end
hl.on("window.close", function(w) unsnapped[w.address] = nil end)
hl.bind(mod .. " + CTRL + left",  function() local w = hl.get_active_window(); if w then place(w, "left") end end)
hl.bind(mod .. " + CTRL + right", function() local w = hl.get_active_window(); if w then place(w, "right") end end)
hl.bind(mod .. " + CTRL + up",    function() local w = hl.get_active_window(); if w then place(w, "fill") end end)
hl.bind(mod .. " + CTRL + down",  function()
    local w = hl.get_active_window()
    if not w then return end
    if w.fullscreen and w.fullscreen ~= 0 then hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" })) end
    restore(w, true)
end)
-- touchpad: three fingers sideways change desktop, up opens Overview, down closes it (pcall: an older Hyprland without
-- hl.gesture must not stop the rest of this file)
pcall(hl.gesture, { fingers = 3, direction = "horizontal", action = "workspace" })
pcall(hl.gesture, { fingers = 3, direction = "up",   action = function() hl.exec_cmd(qs .. " ipc call overview toggle") end })
pcall(hl.gesture, { fingers = 3, direction = "down", action = function() hl.exec_cmd(qs .. " ipc call overview toggle") end })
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
