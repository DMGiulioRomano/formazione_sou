#!/usr/bin/env bash
# F01/F03 — un ospite Rocky 9 (immagine cloud) come net-rocky: e1000 agli slot PCI 3, 8, 9, 10
# come VirtualBox; scheda 1 NAT di QEMU (SSH su 127.0.0.1:2220), 2 tap su h-gestione, 3 tap su i-lan.
# Uso: qemu-rocky.sh seed | avvia | ferma
set -euo pipefail
Q=/var/tmp/review-pr6-v2/qemu; IMG=/var/tmp/review-pr6-v2/img/rocky9.qcow2
PORTA_PROXY="${HTTPS_PROXY##*:}"
case "${1:-}" in
seed)
  mkdir -p $Q/seed
  { echo "#cloud-config"
    echo "hostname: lab-rocky"
    echo "users:"
    echo "  - name: remoto"
    echo "    sudo: ALL=(ALL) NOPASSWD:ALL"
    echo "    shell: /bin/bash"
    echo "    ssh_authorized_keys: ['$(cat /root/.ssh/id_ed25519.pub)']"
    echo "write_files:"
    echo "  - path: /etc/pki/ca-trust/source/anchors/proxy-ca.crt"
    echo "    encoding: b64"
    echo "    content: $(base64 -w0 /root/.ccr/ca-bundle.crt)"
    echo "runcmd:"
    echo "  - update-ca-trust"
    echo "  - sed -i -e 's/^mirrorlist=/#mirrorlist=/' -e 's|^#baseurl=http://dl.rockylinux.org|baseurl=https://dl.rockylinux.org|' /etc/yum.repos.d/rocky*.repo"
    echo "  - echo proxy=http://10.0.2.2:$PORTA_PROXY >> /etc/dnf/dnf.conf"
    # Le condizioni di lab-rocky che contano: il profilo labnet del port scanner su enp0s8
    echo "  - nmcli connection add type ethernet ifname enp0s8 con-name labnet ipv4.method manual ipv4.addresses 192.168.77.10/24"
  } > $Q/seed/user-data
  printf 'instance-id: lab-rocky-1\nlocal-hostname: lab-rocky\n' > $Q/seed/meta-data
  # Rete di cloud-init: solo la scheda NAT in DHCP, come l'installazione di lab-rocky
  printf 'version: 2\nethernets:\n  enp0s3:\n    dhcp4: true\n' > $Q/seed/network-config
  genisoimage -quiet -output $Q/seed.iso -volid cidata -joliet -rock $Q/seed/user-data $Q/seed/meta-data $Q/seed/network-config
  qemu-img create -q -f qcow2 -F qcow2 -b $IMG $Q/rocky.qcow2 ;;
avvia)
  for t in "tapr2 h-gestione" "tapr3 i-lan"; do set -- $t
    ip link show $1 >/dev/null 2>&1 || ip tuntap add $1 mode tap
    ip link set $1 master $2 up; done
  exec qemu-system-x86_64 -machine pc,accel=tcg,smm=off -cpu Nehalem -global PIIX4_PM.acpi-pci-hotplug-with-bridge-support=off -global PIIX4_PM.acpi-root-pci-hotplug=off -smp 2 -m 1024 -nographic -vga none \
    -serial file:$Q/console.log -monitor unix:$Q/monitor.sock,server,nowait \
    -drive file=$Q/rocky.qcow2,if=none,id=d0 -device virtio-blk-pci,drive=d0,addr=0x5 \
    -drive file=$Q/seed.iso,media=cdrom,if=ide \
    -netdev user,id=n1,hostfwd=tcp:127.0.0.1:2220-:22 -device e1000,netdev=n1,mac=08:00:27:00:14:01,addr=0x3 \
    -netdev tap,id=n2,ifname=tapr2,script=no,downscript=no -device e1000,netdev=n2,mac=08:00:27:00:14:02,addr=0x8 \
    -netdev tap,id=n3,ifname=tapr3,script=no,downscript=no -device e1000,netdev=n3,mac=08:00:27:00:14:03,addr=0x9 ;;
ferma)
  echo system_powerdown | nc -U -q1 $Q/monitor.sock || true ;;
*) echo "uso: $0 seed|avvia|ferma" >&2; exit 1 ;;
esac
