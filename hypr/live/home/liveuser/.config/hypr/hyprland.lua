-- Widgdows OS live session
dofile("/usr/share/widgdows/hyprland.lua")
hl.window_rule({ match = { class = "widgdows-welcome" }, float = true, center = true, size = "760 470" })
hl.on("hyprland.start", function()
    hl.exec_cmd("kitty --class widgdows-welcome -e widgdows-welcome")
end)
