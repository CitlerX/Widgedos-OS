-- Widgdows OS live session
dofile("/usr/share/widgdows/hyprland.lua")
hl.window_rule({ match = { class = "widgdows-welcome" }, float = true, center = true, size = "760 470" })
hl.on("hyprland.start", function()
    -- the live USB keeps changes in RAM (Steam alone takes ~4 GB): say so before apps fail with "no space left"
    hl.exec_cmd([[n=0; while sleep 60; do p=$(df --output=pcent / | tail -n1 | tr -dc 0-9); if [ "${p:-0}" -ge 90 ]; then [ $n = 0 ] && notify-send -u critical -a Widgdows "The live USB is almost full" "Its storage lives in memory and is $p% used, so apps may stop working. Close or remove large apps (Steam needs about 4 GB), or install Widgdows OS to keep going."; n=1; else n=0; fi; done]])
    hl.exec_cmd("foot --app-id widgdows-welcome widgdows-welcome")
    -- the shell starts at the same time and its layers took the keyboard: once both are up, hand it to the welcome
    -- window (a slow VM can take a minute or more)
    hl.exec_cmd([[for i in $(seq 90); do hyprctl layers | grep -q widgdows-pulsebar && hyprctl clients | grep -q widgdows-welcome && break; sleep 2; done; sleep 1; hyprctl dispatch 'hl.dsp.focus({ window = "class:widgdows-welcome" })']])
end)
