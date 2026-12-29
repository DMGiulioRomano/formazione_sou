#!/usr/bin/env bash
# Primo avvio della GenericCloud di Rocky 9.8: utente remoto (password remoto, wheel) e chiave del banco
# da cloud-init, poi prep-rocky.sh dentro la VM. Il disco finito è $LAV/vm/base-rocky.qcow2
cd "$(dirname "$0")"; . ./amb.sh; V=$LAV/vm; set -e
qemu-img create -q -f qcow2 -b "$V/rocky-orig.qcow2" -F qcow2 "$V/base-rocky.qcow2"
t=$(mktemp -d); printf 'instance-id: banco\nlocal-hostname: rocky-lab\n' > "$t/meta-data"
K=$(cat "$V/key.pub"); printf '#cloud-config\nssh_pwauth: true\ndisable_root: false\nusers:\n  - name: remoto\n    groups: wheel\n    shell: /bin/bash\n    lock_passwd: false\n    plain_text_passwd: remoto\n    ssh_authorized_keys: ["%s"]\n  - name: root\n    ssh_authorized_keys: ["%s"]\n' "$K" "$K" > "$t/user-data"
genisoimage -quiet -output "$V/seed.iso" -volid cidata -joliet -rock "$t/user-data" "$t/meta-data"; rm -r "$t"
unshare -m sh -c 'mount --bind "$0" /etc/resolv.conf && exec "$@"' "$VBOXSIM_DIR/resolv.conf" qemu-system-x86_64 -accel tcg,thread=multi -cpu max -smp 2 -m 2048 -display none -nodefaults -vga std -daemonize -pidfile "$VBOXSIM_DIR/rocky-prep.pid" \
  -serial "file:$LAV/log/rocky-prep.console" -drive "file=$V/base-rocky.qcow2,if=none,id=d0,cache=unsafe" -device virtio-blk-pci,drive=d0 -drive "file=$V/seed.iso,if=none,id=cd,media=cdrom,readonly=on" -device ide-cd,drive=cd \
  -netdev user,id=n1,hostfwd=tcp:127.0.0.1:2299-:22 -device e1000,netdev=n1 -device virtio-rng-pci
