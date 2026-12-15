-- Widgdows OS live session
dofile("/usr/share/widgdows/hyprland.lua")
hl.window_rule({ match = { class = "widgdows-welcome" }, float = true, center = true, size = "760 470" })
hl.on("hyprland.start", function()
    -- the live user has no password, so its keyring has none either: apps (Spotify, Claude) that store a login
    -- otherwise stop at a "create a keyring" prompt
    hl.exec_cmd("printf '' | gnome-keyring-daemon --unlock --components=secrets >/dev/null")
    hl.exec_cmd("foot --app-id widgdows-welcome widgdows-welcome")
    -- the shell starts at the same time and its layers took the keyboard: once both are up, hand it to the welcome
    -- window (a slow VM can take a minute or more)
    hl.exec_cmd([[for i in $(seq 90); do hyprctl layers | grep -q widgdows-pulsebar && hyprctl clients | grep -q widgdows-welcome && break; sleep 2; done; sleep 1; hyprctl dispatch 'hl.dsp.focus({ window = "class:widgdows-welcome" })']])
end)
