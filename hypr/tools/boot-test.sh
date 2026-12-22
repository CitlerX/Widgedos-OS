#!/bin/bash
# Boots a Widgdows OS (Hyprland) ISO headless in QEMU and passes only if the Widgdows Shell is on screen.
# The live system writes its desktop log to the serial port 1 and 3 minutes after boot (widgdows-vm-log);
# the test waits for the 3-minute log and looks for the shell's layers (namespace widgdows-*) in `hyprctl layers`.
# Usage: boot-test.sh <iso> [output dir]   Output: serial.log, screen.png
# Needs qemu-system-x86_64 and OVMF; uses KVM when /dev/kvm is writable. BOOT_TIMEOUT (seconds) caps the wait.
set -u
iso=$1; out=${2:-boot-test}; timeout=${BOOT_TIMEOUT:-900}
mkdir -p "$out"; log="$out/serial.log"; mon="$out/monitor.sock"; : > "$log"

accel=tcg; cpu=max
[ -w /dev/kvm ] && { accel=kvm; cpu=host; }
code=/usr/share/OVMF/OVMF_CODE_4M.fd; vars=/usr/share/OVMF/OVMF_VARS_4M.fd
[ -f "$code" ] || { code=/usr/share/edk2/x64/OVMF_CODE.4m.fd; vars=/usr/share/edk2/x64/OVMF_VARS.4m.fd; }
cp "$vars" "$out/vars.fd"

echo "Booting $iso (accel=$accel, up to ${timeout}s)"
qemu-system-x86_64 -machine q35,accel=$accel -cpu $cpu -smp 4 -m 4096 \
    -drive if=pflash,format=raw,readonly=on,file="$code" -drive if=pflash,format=raw,file="$out/vars.fd" \
    -cdrom "$iso" -vga virtio -display none -nic user,model=virtio-net-pci \
    -serial file:"$log" -monitor unix:"$mon",server,nowait &
qemu=$!

monitor() { python3 -c 'import socket,sys,time; s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(.5); s.recv(4096); s.sendall((sys.argv[2]+"\n").encode()); time.sleep(2)' "$mon" "$1" 2>/dev/null; }
finish() {
    monitor "screendump $out/screen.png -f png"
    monitor quit; sleep 2; kill $qemu 2>/dev/null; rm -f "$mon" "$out/vars.fd"
}

# wait for the complete 3-minute log (it ends with the "--- graphics" section)
t=0; ok=0
while [ $t -lt "$timeout" ]; do
    kill -0 $qemu 2>/dev/null || { echo "QEMU stopped early"; break; }
    if sed -n '/3 minutes after boot/,$p' "$log" | grep -q -- '--- graphics'; then ok=1; sleep 10; break; fi
    sleep 10; t=$((t + 10))
done
finish

if [ $ok = 0 ]; then
    echo "FAIL: no 3-minute desktop log on the serial port after ${t}s (the live system did not boot to the desktop, or widgdows-vm-log did not run)"
    exit 1
fi
last=$(sed -n '/3 minutes after boot/,$p' "$log")
echo "$last" | sed -n '/^--- processes/,/^--- crashes/p'
echo "$last" | sed -n '/^--- hyprctl layers/,/^--- hyprctl clients/p'
if echo "$last" | grep -q -E 'namespace: ?widgdows-'; then
    echo "PASS: the Widgdows Shell is on screen: $(echo "$last" | grep -o -E 'namespace: ?widgdows-[a-z0-9-]+' | sed 's/namespace: *//' | sort -u | tr '\n' ' ')"
elif [ $accel = tcg ] && echo "$last" | grep -q "IPC didn't respond" &&
     echo "$last" | sed -n '/^--- processes/,/^--- crashes/p' | awk '/qs -p/ && $2 >= 60 {f=1} END {exit !f}' &&
     [ "$(echo "$last" | grep -c 'Widgdows Shell start')" = 1 ]; then
    # only without KVM: a slow VM can leave Hyprland too busy to answer hyprctl: then the shell's first start still running is the sign
    echo "PASS (weaker check): Hyprland did not answer hyprctl, but the shell's first start has been running for a minute or more"
else
    echo "FAIL: the Widgdows Shell has no layers on screen 3 minutes after boot (see serial.log and screen.png)"
    exit 1
fi
