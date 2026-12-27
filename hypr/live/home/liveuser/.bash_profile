# Widgdows OS live: start the desktop on the first screen
[[ -f ~/.bashrc ]] && . ~/.bashrc
if [[ -z $WAYLAND_DISPLAY && $(tty) == /dev/tty1 ]]; then
    exec widgdows-session
fi
