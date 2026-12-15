-- Widgdows OS live session
dofile("/usr/share/widgdows/hyprland.lua")
hl.window_rule({ match = { class = "widgdows-welcome" }, float = true, center = true, size = "760 470" })
hl.on("hyprland.start", function()
    hl.exec_cmd("foot --app-id widgdows-welcome widgdows-welcome")
    -- the shell starts at the same time and its layers took the keyboard: hand it to the welcome window
    hl.exec_cmd([[sleep 6; hyprctl dispatch 'hl.dsp.focus({ window = "class:widgdows-welcome" })']])
end)
