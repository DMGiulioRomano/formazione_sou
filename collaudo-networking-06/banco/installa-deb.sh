#!/usr/bin/env bash
# deb-base dalla netinst ufficiale 13.8.0, con deb-preseed.cfg, in QEMU: installa-deb.sh; log in $LAV/log/deb-inst.console
cd "$(dirname "$0")"; B=$PWD; . ./amb.sh; V=$LAV/vm; set -e
t=$(mktemp -d); cp deb-preseed.cfg "$t/preseed.cfg"; cp "$V/di/install.amd/initrd.gz" "$V/di/initrd-p.gz"
(cd "$t" && echo preseed.cfg | cpio -o -H newc --quiet | gzip) >> "$V/di/initrd-p.gz"; rm -r "$t"
qemu-img create -q -f qcow2 "$V/deb-inst.qcow2" 20G
# stessa scheda e stesso slot delle VM del banco: così la scheda si chiama enp0s3
exec unshare -m sh -c 'mount --bind "$0" /etc/resolv.conf && exec "$@"' "$VBOXSIM_DIR/resolv.conf" qemu-system-x86_64 -accel tcg,thread=multi -cpu max -smp 3 -m 2048 -display none -nodefaults -vga std \
  -global PIIX4_PM.acpi-root-pci-hotplug=off -global PIIX4_PM.acpi-pci-hotplug-with-bridge-support=off -no-reboot -serial "file:$LAV/log/deb-inst.console" \
  -kernel "$V/di/install.amd/vmlinuz" -initrd "$V/di/initrd-p.gz" -append "auto=true priority=critical preseed/file=/preseed.cfg netcfg/get_hostname=deb-base netcfg/get_domain= DEBIAN_FRONTEND=text console=ttyS0 ---" \
  -drive "file=$V/deb.iso,if=none,id=cd,media=cdrom,readonly=on" -device ide-cd,drive=cd -drive "file=$V/deb-inst.qcow2,if=none,id=d0,cache=unsafe" -device virtio-blk-pci,drive=d0,addr=0x1c \
  -netdev user,id=n1 -device e1000,netdev=n1,addr=0x3,mac=08:00:27:de:b0:01 -device virtio-rng-pci,addr=0x1d
