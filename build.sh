#!/usr/bin/env bash
# Builds the Widgdows OS ISO from scratch: CachyOS' own ISO recipe (archiso) with Widgdows built in.
# Runs on Arch Linux / CachyOS as a normal user with sudo (GitHub Actions runs it in an Arch container).
# Needs: archiso mkinitcpio-archiso squashfs-tools grub git nodejs npm, and the CachyOS repository + keyring.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
CACHY_REPO=https://github.com/CachyOS/CachyOS-Live-ISO.git
CACHY_REF=03b8f5ea37907f2cd9b1752d83e1d26b5358684f   # CachyOS ISO recipe this was made and checked against
APP_REPO=https://github.com/CitlerX/Widgdows-app.git
APP_REF=61bc37c                                      # Widgdows 0.15.5; app/widgdows-linux.patch adds the Linux version on top
W="$HERE/work"
OUT="$HERE/out"
say() { printf '\n==> %s\n' "$*"; }

sudo rm -rf "$W"; mkdir -p "$W" "$OUT"

say "1/4 Building Widgdows for Linux"
if [ -n "${APP_DIR:-}" ]; then mkdir -p "$W/app/dist"; cp -a "$APP_DIR" "$W/app/dist/linux-unpacked"; else  # APP_DIR: use an app you already built
git clone -q "$APP_REPO" "$W/app"
git -C "$W/app" checkout -q "$APP_REF"
git -C "$W/app" apply "$HERE/app/widgdows-linux.patch"
( cd "$W/app" && npm ci --no-audit --no-fund --omit=optional && npx electron-builder --linux dir --publish never -c.npmRebuild=false ); fi
[ -x "$W/app/dist/linux-unpacked/widgdows" ] || { echo "Widgdows build failed"; exit 1; }

say "2/4 CachyOS ISO recipe"
git clone -q "$CACHY_REPO" "$W/iso"
git -C "$W/iso" checkout -q "$CACHY_REF"
A="$W/iso/archiso"

say "3/4 Making it Widgdows OS"
# Everything Widgdows OS puts on the system (the installer copies the same files to the installed system)
cp -a "$HERE/rootfs/." "$A/airootfs/"
mkdir -p "$A/airootfs/opt"
cp -a "$W/app/dist/linux-unpacked" "$A/airootfs/opt/widgdows"
rm -rf "$W/app"   # frees space for the ISO build
# The live session: Widgdows at login, no CachyOS welcome window, "Install Widgdows OS" on the desktop
mkdir -p "$A/airootfs/etc/skel"
cp -a "$HERE/rootfs/usr/share/widgdows-os/skel/." "$A/airootfs/etc/skel/"
cp -a "$HERE/live/skel/." "$A/airootfs/etc/skel/"
install -Dm644 "$HERE/live/widgdows-install.desktop" "$A/airootfs/usr/share/applications/widgdows-install.desktop"
# Name
install -m644 "$HERE/rootfs/usr/share/widgdows-os/os-release" "$A/airootfs/etc/os-release"
install -m644 "$HERE/live/hostname" "$A/airootfs/etc/hostname"
# Helper programs Widgdows uses (music, sound, brightness, glass)
printf '%s\n' playerctl libpulse brightnessctl xorg-xprop libxss >> "$A/packages_desktop.x86_64"
# The live session shows Widgdows, not the CachyOS welcome window ("Install Widgdows OS" is on the desktop)
sed -i '/^cachyos-hello$/d' "$A/packages_desktop.x86_64"
# Permissions inside the ISO
sed -i '/^file_permissions=(/a\  ["/opt/widgdows/chrome-sandbox"]="0:0:4755"\n  ["/usr/bin/widgdows"]="0:0:755"\n  ["/usr/bin/widgdows-session"]="0:0:755"\n  ["/usr/bin/widgdows-os-apply"]="0:0:755"\n  ["/usr/bin/widgdows-os-install-target"]="0:0:755"\n  ["/usr/bin/widgdows-calamares-setup"]="0:0:755"\n  ["/usr/bin/widgdows-claude-install"]="0:0:755"' "$A/profiledef.sh"
sed -i -e 's|^iso_publisher=.*|iso_publisher="Widgdows OS <https://github.com/CitlerX/Widgedos-OS>"|' \
       -e 's|^iso_application=.*|iso_application="Widgdows OS Live/Install"|' "$A/profiledef.sh"
# The installer: Widgdows OS name, logo, colours and the step that installs Widgdows OS
sed -i 's|^\(\s*\)exec pkexec-wrapper calamares|\1sudo /usr/bin/widgdows-calamares-setup\n&|' "$A/airootfs/usr/local/bin/calamares-online.sh"
grep -q widgdows-calamares-setup "$A/airootfs/usr/local/bin/calamares-online.sh" || { echo "Could not hook the installer"; exit 1; }
# Boot menu: name and picture
sed -i -E -e '/^\s*menuentry "/ s/CachyOS/Widgdows OS/' "$A/grub/grub.cfg" "$A/grub/loopback.cfg" 2>/dev/null || true
sed -i -E -e '/MENU (LABEL|TITLE)|^\s*(It allows|Boot the)/ s/CachyOS/Widgdows OS/g' "$A"/syslinux/*.cfg
find "$A/efiboot" -name '*.conf' -exec sed -i -E '/^title/ s/CachyOS/Widgdows OS/' {} + 2>/dev/null || true
cp "$HERE/boot/splash.png" "$A/grub/splash.png"
cp "$HERE/boot/splash.png" "$A/syslinux/splash.png"

say "4/4 Building the ISO (this is the long part)"
[ -z "${SKIP_ISO:-}" ] || { echo "SKIP_ISO set: stopping here, profile is in $A"; exit 0; }
( cd "$W/iso" && ./buildiso.sh -p desktop -w )
ISO=$(ls "$W/iso/out/desktop/"*.iso | head -n1)
NAME="Widgdows-OS-$(date +%Y.%m.%d).iso"
mv "$ISO" "$OUT/$NAME"
( cd "$OUT" && sha256sum "$NAME" > "$NAME.sha256" )
sudo rm -rf "$W"
say "Done: out/$NAME"
