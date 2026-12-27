# Widgdows OS (Hyprland edition): where we are (2026-12-15)

Branch `hyprland`. Every push builds an ISO on GitHub Actions (`.github/workflows/build-hypr.yml`, ~35 min)
and publishes it as a release `hypr-vYYYY.MM.DD-<run>` (ISO in two .part files + sha256).

## The open bug: grey screen, no desktop
In VirtualBox and VMware the live ISO boots, Hyprland 0.57.2 runs (grey background + Hyprland's splash text),
but the Widgdows Shell (Quickshell, `hypr/shell`) never shows.

Found so far:
- Hyprland *does* run the config's start commands (`hyprpolkitagent` is running).
- `hypr/bin/widgdows-shell-start` (wrapper that starts `qs -p /usr/share/widgdows/shell`, logs to
  `~/.cache/widgdows/shell.log`, retries with software rendering) quit before starting qs: it used
  `while hyprctl version` and that check failed. Fixed in faa4cba (uses `pgrep -x Hyprland`), not yet tested.
- In VirtualBox, qs with the vmwgfx 3D driver died with `invalid arguments for wl_surface.attach` / EGL errors;
  with `LIBGL_ALWAYS_SOFTWARE=1` it started. In VMs the wrapper and `hyprland.lua` now set that.
- Quickshell is rebuilt in the ISO build against the ISO's Qt (Arch's was built for Qt 6.12.0, ISO has 6.12.1);
  the `[widgdows]` repo is put before `[core]` so ours wins.
- `hypr/bin/widgdows-session` also starts the shell (besides `hl.on("hyprland.start")`); a flock keeps one copy.

## How to test (on the Windows PC)
- `C:\Users\vilhe\Downloads\Start Widgdows OS i VMware.cmd` runs `Widgdows-OS-VMware.ps1`: downloads the newest
  `hypr-v*` release, points the VMware VM (`Downloads\Widgdows OS VMware\Widgdows OS.vmx`) at it, starts it.
- The live system in a VM runs `widgdows-vm-log` (root service) which writes processes, shell.log, Hyprland errors,
  `hyprctl configerrors/layers/clients` and the journal to the serial port 1 and 3 minutes after boot.
  VMware saves that as `Downloads\Widgdows OS VMware\serial.log`: read it there.
- Keyboard in the VM: Ctrl+Alt is VMware's hotkey (and Ctrl+Alt+Space is Claude's), so Ctrl+Alt+F-keys don't reach
  the VM unless the VMware hotkey is changed. `Ctrl+Alt+T` (foot) has the same problem.

## Next step
Check that the build for faa4cba (or later) succeeded, run the VMware script, read serial.log. If shell.log now shows
qs errors, fix them; if the desktop shows, test menu bar, Pulse Island/notch, PulseBar, Grove, Controls, widgets,
traffic lights (hyprbars).

## Other open items
- Widgdows-app (Windows): branch `mac-desktop` (0.16.0) is not merged to `main`, no GitHub release yet:
  ask the user before pushing main or making a release.
- App widget groups (Shift+click, Group) and the custom HTML/CSS widget are ported. The custom widget uses Qt rich text, so flex/grid layouts and animations from the app don't work. The app's macclock, macweather, macnotes, macremind and count are covered by the shell's own Clock, Weather, Notes, To do and Countdown widgets.
