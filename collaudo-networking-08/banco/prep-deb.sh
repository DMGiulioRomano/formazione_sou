#!/usr/bin/env bash
# Chiave del banco sulla deb-base installata dalla netinst ufficiale 13.8.0 (preseed: utente remoto,
# root senza password, «SSH server» e «standard system utilities»). Gira in un chroot; $1 è la chiave.
set -e
# Installata in una macchina QEMU, dove la scheda è ens3; negli slot di VirtualBox è enp0s3
sed -i "s/ens3/enp0s3/g" /etc/network/interfaces
for u in root home/remoto; do mkdir -p /$u/.ssh; echo "$1" > /$u/.ssh/authorized_keys; chmod 700 /$u/.ssh; done; chown -R remoto:remoto /home/remoto/.ssh
cat /etc/network/interfaces /etc/hosts; id remoto; ls /etc/nftables.conf; systemctl list-unit-files --state=enabled --no-pager --no-legend | awk '{printf $1" "}'; echo
dpkg -l | awk '/^ii +(dhcpcd|dhcpcd-base|isc-dhcp-client|ifupdown|dnsmasq|dnsmasq-base|sudo|openssh-server|nftables|systemd|linux-image-amd64|tcpdump) /{print $2,$3}'
grep -n console /etc/default/grub; cat /etc/machine-id; cat /etc/debian_version
