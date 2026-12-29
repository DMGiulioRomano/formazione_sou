#!/usr/bin/env bash
# mini.sh crea|entra <comando...>|via: un banco piccolo per provare solo lo script del guasto 06, accanto a quello intero.
# Una Rocky vera, dallo stesso disco, in uno spazio dei nomi di rete suo. Il router (192.168.20.1) è un dnsmasq con i nomi
# della lezione, 1.1.1.1 un dnsmasq che dice NXDOMAIN a tutto; VBoxManage è uno stub: tre VM, tutte accese.
# Non sostituisce il banco intero: lì si riprova ogni caso che dà un reperto.
cd "$(dirname "$0")"; export LAV=${LAV:-/home/user/banco} BANCO=$PWD; N=${N:-mini7}; M=$LAV/$N; ns() { ip netns exec $N "$@"; }
case $1 in
crea)
  mkdir -p "$M/bin"; ip netns add $N; ns ip link set lo up; ns ip addr add 1.1.1.1/32 dev lo; ns sysctl -qw net.ipv4.ip_unprivileged_port_start=0
  for b in "g8 192.168.56.1" "g9 192.168.20.1"; do set -- $b; ns ip tuntap add $1 mode tap; ns ip addr add $2/24 dev $1; ns ip link set $1 up; done
  printf 'domain=filiale.internal\nlocal=/filiale.internal/\nhost-record=net-arch.filiale.internal,192.168.10.10\nhost-record=net-debian.filiale.internal,192.168.10.1\nhost-record=net-debian.filiale.internal,192.168.20.1\nhost-record=net-rocky.filiale.internal,192.168.20.20\ncname=sito.filiale.internal,net-rocky.filiale.internal\nlocal-ttl=300\nno-hosts\nno-resolv\nserver=1.1.1.1\nbogus-priv\nlisten-address=192.168.20.1\nbind-interfaces\nport=53\n' > "$M/dns.conf"
  ns dnsmasq --conf-file="$M/dns.conf" --pid-file="$M/dns.pid" --user=root
  ns dnsmasq --conf-file=/dev/null --listen-address=1.1.1.1 --bind-interfaces --no-hosts --no-resolv --address='/#/' --pid-file="$M/pub.pid" --user=root
  printf '#!/bin/sh\ncase "$1" in list) printf "\\"net-arch\\" {1}\\n\\"net-debian\\" {2}\\n\\"net-rocky\\" {3}\\n";; *) echo VMState=\\"running\\";; esac\n' > "$M/bin/VBoxManage"; chmod +x "$M/bin/VBoxManage"
  qemu-img create -q -f qcow2 -b "$LAV/vm/base-rocky.qcow2" -F qcow2 "$M/d.qcow2"
  ns qemu-system-x86_64 -name $N -accel tcg,thread=multi -cpu max,-erms,-fsrm,-fzrm,-fsrs,-fsrc -smp 2 -m 1536 -display none -nodefaults -vga std -daemonize -pidfile "$M/pid" -serial "file:$M/console" \
    -global PIIX4_PM.acpi-root-pci-hotplug=off -global PIIX4_PM.acpi-pci-hotplug-with-bridge-support=off -drive "file=$M/d.qcow2,if=none,id=d0,cache=unsafe" -device virtio-blk-pci,drive=d0,addr=0x1c -device virtio-rng-pci,addr=0x1d \
    -netdev user,id=n1,hostfwd=tcp:127.0.0.1:2298-:22 -device e1000,netdev=n1,addr=0x3 -netdev tap,id=n2,ifname=g8,script=no,downscript=no -device e1000,netdev=n2,addr=0x8,mac=08:00:27:06:00:08 -netdev tap,id=n3,ifname=g9,script=no,downscript=no -device e1000,netdev=n3,addr=0x9,mac=08:00:27:06:00:09 ;;
entra) shift; export VBOXSIM_DIR=$M KIT MINI=1; ns env PATH="$M/bin:$PATH" "$@" ;;
via) kill "$(cat "$M/pid")" "$(cat "$M/dns.pid")" "$(cat "$M/pub.pid")"; sleep 1; ip netns del $N; rm -f "$M/d.qcow2" ;;
esac
