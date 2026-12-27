#!/usr/bin/env bash
# Builds Widgdows OS (Hyprland edition) from scratch on Arch Linux:
# Arch's official ISO profile (releng) + the Widgdows desktop (Hyprland + Widgdows Shell).
# Runs as a normal user with sudo on Arch (GitHub Actions runs it in an Arch container). Needs: archiso git base-devel.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
H="$HERE/hypr"
W="$HERE/work-hypr"
OUT="$HERE/out"
say() { printf '\n==> %s\n' "$*"; }

sudo rm -rf "$W"; mkdir -p "$W/repo" "$OUT"

say "1/4 The Widgdows Shell package"
# (Orchard's photo wallpapers are in hypr/wallpapers/photos: CC0 photos from budgie-backgrounds)
( cd "$H/pkg" && PKGDEST="$W/repo" makepkg -f -d --noconfirm )
# the macOS-style icons and cursors (widgdows-shell depends on them, so this one must build)
( cd "$H/themes" && PKGDEST="$W/repo" makepkg -s -f --noconfirm )
# Quickshell, rebuilt against the Qt that goes on the ISO: Quickshell uses Qt's private parts, so a Quickshell
# built for another Qt (even 6.12.0 vs 6.12.1) can crash and leave the screen empty. Our build gets a higher
# pkgrel (x.1) so pacman takes it over Arch's. Optional: Arch's own Quickshell is used if this fails.
if git clone -q --depth 1 https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git "$W/qs" \
   && sed -i -E 's/^pkgrel=([0-9]+).*/pkgrel=\1.1/' "$W/qs/PKGBUILD" \
   && ( cd "$W/qs" && PKGDEST="$W/repo" makepkg -s -f --noconfirm --needed --nocheck --skippgpcheck ); then
  echo "Quickshell: rebuilt against Qt $(pacman -Q qt6-base | cut -d' ' -f2)"
else echo "Quickshell: could not be rebuilt, Arch's package is used"; fi
# Wallpaper Engine for Linux, from the AUR (prebuilt for x86-64-v3 CPUs: most made since 2015). Optional: the ISO is built without it if this fails.
if git clone -q --depth 1 https://aur.archlinux.org/linux-wallpaperengine-v3-bin.git "$W/lwe" \
   && ( cd "$W/lwe" && PKGDEST="$W/repo" makepkg -s -f --noconfirm --needed ); then echo "Wallpaper Engine for Linux: built"
else echo "Wallpaper Engine for Linux: could not be built, left out"; fi
# Traffic lights on every window (hyprbars, built for the Hyprland in Arch today). Optional too.
if ( cd "$H/hyprbars" && PKGDEST="$W/repo" makepkg -s -f --noconfirm --needed ); then echo "hyprbars: built"; HB=1
else echo "hyprbars: could not be built, windows get no title bars"; HB=0; fi
# Claude, the desktop app: Anthropic ships it as a .deb only, so it is repackaged here (newest version). Optional.
CLAUDE_REPO=https://downloads.claude.ai/claude-desktop/apt/stable
# (awk reads a file, not a pipe: its early exit would break the pipe and fail under pipefail)
if curl -fsSL -o "$W/claude-packages" "$CLAUDE_REPO/dists/stable/main/binary-amd64/Packages" \
   && CLAUDE_VER=$(awk '/^Package: claude-desktop$/{p=1} p&&/^Version:/{print $2; exit}' "$W/claude-packages") \
   && CLAUDE_DEB=$(awk '/^Package: claude-desktop$/{p=1} p&&/^Filename:/{print $2; exit}' "$W/claude-packages") \
   && [ -n "$CLAUDE_VER" ] && [ -n "$CLAUDE_DEB" ] \
   && ( cd "$H/claude-desktop" && CLAUDE_VER="$CLAUDE_VER" CLAUDE_DEB="$CLAUDE_DEB" PKGDEST="$W/repo" makepkg -s -f --noconfirm --needed ); then
  echo "Claude desktop: $CLAUDE_VER"; CL=1
else echo "Claude desktop: could not be packaged, left out"; CL=0; fi
repo-add -q "$W/repo/widgdows.db.tar.gz" "$W"/repo/*.pkg.tar.zst

say "2/4 Arch Linux ISO profile (releng)"
cp -r "${RELENG:-/usr/share/archiso/configs/releng}" "$W/profile"
P="$W/profile"; A="$P/airootfs"

say "3/4 Making it Widgdows OS"
# The live system gets the same package repository on the USB stick, so the installer can install the Widgdows Shell
mkdir -p "$A/opt/widgdows" "$A/etc"
cp -r "$W/repo" "$A/opt/widgdows/repo"
cp "$P/pacman.conf" "$A/etc/pacman.conf"
# [widgdows] comes before [core]: pacman takes a package from the first repository that has it (our Quickshell)
sed -i 's|^\[core\]|[widgdows]\nSigLevel = Optional TrustAll\nServer = file:///opt/widgdows/repo\n\n[core]|' "$A/etc/pacman.conf"
# multilib (32-bit libraries) for Steam, on the live USB and in the installer
sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' "$A/etc/pacman.conf" "$P/pacman.conf"
# ... and the ISO build uses the repository where it was just built
sed -i "s|^\\[core\\]|[widgdows]\\nSigLevel = Optional TrustAll\\nServer = file://$W/repo\\n\\n[core]|" "$P/pacman.conf"

# Packages on the live USB
printf '%s\n' widgdows-shell sudo firefox spotify-launcher mesa vulkan-swrast >> "$P/packages.x86_64"
[ "$HB" = 1 ] && echo widgdows-hyprbars >> "$P/packages.x86_64"
# preinstalled apps: Discord, Steam (with the 32-bit graphics drivers it needs), and Claude when it could be packaged
printf '%s\n' discord steam lib32-mesa lib32-vulkan-swrast >> "$P/packages.x86_64"
[ "$CL" = 1 ] && echo claude-desktop >> "$P/packages.x86_64"

# A live user with the Widgdows desktop, logged in automatically on the first screen
echo 'liveuser:x:1000:1000:Widgdows:/home/liveuser:/bin/bash' >> "$A/etc/passwd"
echo 'liveuser::14871::::::' >> "$A/etc/shadow"
printf 'root:x:0:root\nwheel:x:998:liveuser\nliveuser:x:1000:\n' > "$A/etc/group"
printf 'root:::root\nwheel:!*::liveuser\nliveuser:!*::\n' > "$A/etc/gshadow"
mkdir -p "$A/etc/sudoers.d"
echo 'liveuser ALL=(ALL) NOPASSWD: ALL' > "$A/etc/sudoers.d/liveuser"
sed -i 's/--autologin root/--autologin liveuser/' "$A/etc/systemd/system/getty@tty1.service.d/autologin.conf"
grep -q 'autologin liveuser' "$A/etc/systemd/system/getty@tty1.service.d/autologin.conf" || { echo "Could not set the live auto-login"; exit 1; }
cp -a "$H/live/home" "$A/"
cat > "$A/etc/systemd/system/widgdows-live-home.service" <<'UNIT'
[Unit]
Description=Widgdows OS live user's home
Before=getty@tty1.service

[Service]
Type=oneshot
ExecStart=/usr/bin/chown -R liveuser:liveuser /home/liveuser

[Install]
WantedBy=multi-user.target
UNIT
ln -sf ../widgdows-live-home.service "$A/etc/systemd/system/multi-user.target.wants/widgdows-live-home.service"
install -Dm755 "$H/bin/widgdows-welcome" "$H/bin/widgdows-install" "$H/bin/widgdows-vm-log" -t "$A/usr/local/bin/"
# In a virtual machine the live system writes its desktop logs to the serial port (the test scripts save it to a file)
cat > "$A/etc/systemd/system/widgdows-vm-log.service" <<'UNIT'
[Unit]
Description=Widgdows OS desktop logs to the serial port (virtual machines)
ConditionVirtualization=vm
After=getty@tty1.service

[Service]
Type=simple
ExecStart=/usr/local/bin/widgdows-vm-log

[Install]
WantedBy=multi-user.target
UNIT
ln -sf ../widgdows-vm-log.service "$A/etc/systemd/system/multi-user.target.wants/widgdows-vm-log.service"
mkdir -p "$A/usr/share/applications"
cat > "$A/usr/share/applications/widgdows-install.desktop" <<'DESK'
[Desktop Entry]
Type=Application
Name=Install Widgdows OS
# foot draws without 3D, so it opens in every virtual machine
Exec=foot --app-id widgdows-welcome widgdows-install
Icon=system-software-install
DESK

# NetworkManager and Bluetooth instead of systemd-networkd and iwd (the shell's Wi-Fi switch talks to NetworkManager)
rm -f "$A"/etc/systemd/system/multi-user.target.wants/{systemd-networkd,iwd}.service \
      "$A/etc/systemd/system/sockets.target.wants/systemd-networkd.socket" \
      "$A/etc/systemd/system/network-online.target.wants/systemd-networkd-wait-online.service" \
      "$A/etc/systemd/system/dbus-org.freedesktop.network1.service"
# masked too: releng also starts systemd-networkd through its sockets, and two network managers fought over the
# network card (seen in VMware: "Foreign process 'NetworkManager' changed sysctl ... conflicting with our setting")
for u in systemd-networkd.service systemd-networkd.socket systemd-networkd-varlink.socket systemd-networkd-wait-online.service iwd.service; do
  ln -sf /dev/null "$A/etc/systemd/system/$u"
done
rm -f "$A"/etc/systemd/system/sockets.target.wants/systemd-networkd*.socket
ln -sf /usr/lib/systemd/system/NetworkManager.service "$A/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
ln -sf /usr/lib/systemd/system/bluetooth.service "$A/etc/systemd/system/multi-user.target.wants/bluetooth.service"

# Name
install -m644 "$H/os-release" "$A/etc/os-release"
echo widgdows > "$A/etc/hostname"
# Copenhagen time, like the installer's default (change it in Settings > General > Time zone)
ln -sf /usr/share/zoneinfo/Europe/Copenhagen "$A/etc/localtime"
rm -f "$A/etc/motd"
sed -i -e 's/^iso_name=.*/iso_name="widgdows-os"/' \
       -e 's/^iso_label=.*/iso_label="WIDGDOWS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"/' \
       -e 's|^iso_publisher=.*|iso_publisher="Widgdows OS <https://github.com/CitlerX/Widgedos-OS>"|' \
       -e 's|^iso_application=.*|iso_application="Widgdows OS Live/Install"|' "$P/profiledef.sh"
# (the live user's keyring is a plain, unencrypted file on purpose: no password exists to lock it with, and
#  without it Spotify and Claude stop at "Choose password for new keyring". Live USB only, never installed.)
sed -i '/^file_permissions=(/a\  ["/etc/sudoers.d"]="0:0:750"\n  ["/etc/sudoers.d/liveuser"]="0:0:440"\n  ["/etc/gshadow"]="0:0:400"\n  ["/home/liveuser"]="1000:1000:750"\n  ["/home/liveuser/.local/share/keyrings"]="1000:1000:700"\n  ["/home/liveuser/.local/share/keyrings/default"]="1000:1000:600"\n  ["/home/liveuser/.local/share/keyrings/Default.keyring"]="1000:1000:600"\n  ["/usr/local/bin/widgdows-welcome"]="0:0:755"\n  ["/usr/local/bin/widgdows-install"]="0:0:755"\n  ["/usr/local/bin/widgdows-vm-log"]="0:0:755"' "$P/profiledef.sh"
# Boot menu
grep -rl 'Arch Linux' "$P/efiboot" "$P/syslinux" "$P/grub" 2>/dev/null | xargs -r sed -i 's/Arch Linux/Widgdows OS/g'
# the live system keeps changes in RAM; archiso's default of 256 MB fills up as soon as an app downloads anything
grep -rl 'archisobasedir=' "$P/efiboot" "$P/syslinux" "$P/grub" 2>/dev/null | xargs -r sed -i 's/archisobasedir=[^ ]*/& cow_spacesize=75%/'

say "4/4 Building the ISO"
[ -z "${SKIP_ISO:-}" ] || { echo "SKIP_ISO set: the profile is in $P"; exit 0; }
sudo mkarchiso -v -w "$W/work" -o "$W/iso" "$P"
ISO=$(ls "$W"/iso/*.iso | head -n1)
NAME="Widgdows-OS-Hyprland-$(date +%Y.%m.%d).iso"
sudo mv "$ISO" "$OUT/$NAME"
sudo chown "$(id -u):$(id -g)" "$OUT/$NAME"
( cd "$OUT" && sha256sum "$NAME" > "$NAME.sha256" )
# the packages, as the online repository installed systems update from (CI publishes it as the hypr-repo release)
rm -rf "$HERE/repo-out"; mkdir -p "$HERE/repo-out"; cp -L "$W"/repo/*.pkg.tar.zst "$W"/repo/widgdows.db "$W"/repo/widgdows.files "$HERE/repo-out/"
sudo rm -rf "$W"
say "Done: out/$NAME"
