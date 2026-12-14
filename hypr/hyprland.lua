-- Widgdows OS: Hyprland settings (Hyprland 0.55+ Lua config).
-- Your own ~/.config/hypr/hyprland.lua loads this file first; put your changes after that line.
local W  = "/usr/share/widgdows"
local qs = "qs -p " .. W .. "/shell"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland")

hl.on("hyprland.start", function()
    hl.exec_cmd(qs)
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("dunst")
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

-- smooth, springy motion
hl.curve("glide", { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("soft",  { type = "spring", mass = 1, stiffness = 220, damping = 24 })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4,   spring = "soft",  style = "popin 88%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2,   bezier = "glide", style = "popin 88%" })
hl.animation({ leaf = "windows",    enabled = true, speed = 4,   spring = "soft" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "glide" })
hl.animation({ leaf = "layersIn",   enabled = true, speed = 3,   bezier = "glide", style = "fade" })
hl.animation({ leaf = "layersOut",  enabled = true, speed = 2,   bezier = "glide", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4,   bezier = "glide", style = "slide" })

-- liquid glass: Hyprland blurs what is behind the dock, the launcher and the settings panel
-- (the desktop cards bend the wallpaper themselves; with a Wallpaper Engine wallpaper Hyprland blurs behind them too)
hl.layer_rule({ match = { namespace = "^widgdows-(dock|launcher|settings|desktop)$" }, blur = true, ignore_alpha = 0.01 })

-- keys
local mod = "SUPER"
hl.bind(mod .. " + SUPER_L", hl.dsp.exec_cmd(qs .. " ipc call launcher toggle"), { release = true })  -- tap Super: apps
hl.bind(mod .. " + SPACE",   hl.dsp.exec_cmd(qs .. " ipc call launcher toggle"))
hl.bind(mod .. " + I",       hl.dsp.exec_cmd(qs .. " ipc call settings toggle"))
hl.bind(mod .. " + RETURN",  hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + E",       hl.dsp.exec_cmd("nautilus"))
hl.bind(mod .. " + B",       hl.dsp.exec_cmd("firefox"))
hl.bind(mod .. " + Q",       hl.dsp.window.close())
hl.bind(mod .. " + F",       hl.dsp.window.fullscreen())
hl.bind(mod .. " + V",       hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + L",       hl.dsp.exec_cmd("hyprlock -c " .. W .. "/hyprlock.conf"))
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
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set 5%+"),                          { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"),                          { locked = true, repeating = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
