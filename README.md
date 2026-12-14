<p align="center"><img src="rootfs/usr/share/widgdows-os/widgdows-os.png" width="128" alt="Widgdows OS"></p>

# Widgdows OS

An operating system built on CachyOS (Arch Linux), with **Widgdows** as the desktop: the notch, the dock, the start menu and glass widgets, the red vinyl wallpaper and a dark theme. It starts on its own boot screen and has its own installer.

It is built from scratch with CachyOS' own ISO recipe (archiso), with Widgdows built in.

## Download

Open **Releases** and download all the `.part` files of the newest version, then put them together (the steps are in the release notes; GitHub allows at most 2 GB per file).
Try it in VirtualBox first (Type: Linux, Arch Linux 64-bit, 8 GB RAM, EFI on), or write it to a USB stick with Rufus (DD mode) or Ventoy.

## How it is built

GitHub builds the ISO on every push to `main` (see the **Actions** tab), or when you press **Run workflow** there. It takes about an hour.
`build.sh` does the work and can also run on an Arch / CachyOS PC: `./build.sh` (needs `archiso mkinitcpio-archiso squashfs-tools grub git nodejs npm`).

1. Builds Widgdows for Linux (Widgdows-app + `app/widgdows-linux.patch`).
2. Takes CachyOS' ISO recipe (a fixed, tested version).
3. Puts Widgdows OS in: name, boot menu, installer, theme, wallpaper, boot screen, Widgdows at login.
4. Builds the ISO.

## What is in it

| | |
|---|---|
| Boot menu | "Widgdows OS" with its own picture |
| Live desktop | Widgdows starts by itself; "Install Widgdows OS" is on the desktop |
| Installer | The CachyOS installer as the Widgdows OS installer: own name, logo and colours; it installs Plasma, Widgdows, the helper tools and Steam |
| Installed system | Named Widgdows OS, red vinyl boot animation, dark theme and wallpaper, Widgdows is the desktop from the first login: dock, notch, start menu on the Meta key and widgets (open the editor with Ctrl+Alt+E to change the layout) |
| Claude | The Claude desktop app is downloaded from Anthropic during the installation, and Claude Code (`claude` in a terminal) is installed for your user. Anthropic makes the Linux app for Ubuntu and Debian (beta), so on Widgdows OS it may not start; Claude Code always works. Update the app with `sudo widgdows-claude-install` |
| Games | Steam with Proton. Games with Easy Anti-Cheat or BattlEye run when the developer allows Linux; games with kernel anti-cheat (Valorant, League of Legends) do not run on any Linux |

## Files

- `build.sh` — builds the ISO
- `.github/workflows/build-iso.yml` — builds it on GitHub and publishes the release
- `rootfs/` — everything that goes into the system (the theme, wallpaper, boot screen, installer scripts)
- `live/` — things only for the live session (the "Install Widgdows OS" shortcut)
- `app/widgdows-linux.patch` — the Linux version of Widgdows
- `rootfs/usr/bin/widgdows-calamares-setup` — turns the CachyOS installer into the Widgdows OS installer
- `rootfs/usr/bin/widgdows-os-install-target` — puts Widgdows OS on the new system at the end of the installation
- `rootfs/usr/bin/widgdows-os-apply` — name, boot screen and Widgdows at login
- `tools/make-art.py` — draws all the artwork (`pip install cairocffi`)

