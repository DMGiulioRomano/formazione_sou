#!/usr/bin/env bash
# Dall'immagine ufficiale GenericCloud di Rocky 9.8 alla lab-rocky: nomi delle schede prevedibili,
# cloud-init spento, firewalld acceso come nell'installazione da ISO. Gira dentro la VM come root.
set -e
touch /etc/cloud/cloud-init.disabled
grubby --update-kernel=ALL --remove-args="net.ifnames=0 biosdevname=0" ; grubby --update-kernel=ALL --args="console=ttyS0"
rm -f /etc/sysconfig/network-scripts/ifcfg-* /etc/NetworkManager/system-connections/*
sed -i 's/^GRUB_CMDLINE_LINUX=.*/GRUB_CMDLINE_LINUX="console=ttyS0"/' /etc/default/grub
sed -i 's/^mirrorlist=/#mirrorlist=/; s|^#baseurl=http://dl.rockylinux.org/$contentdir/$releasever|baseurl=http://dl.rockylinux.org/vault/rocky/9.8|' /etc/yum.repos.d/rocky.repo
sed -i 's/^mirrorlist=/#mirrorlist=/; s|^#baseurl=http://dl.rockylinux.org/$contentdir/$releasever|baseurl=http://dl.rockylinux.org/vault/rocky/9.8|' /etc/yum.repos.d/rocky-extras.repo
dnf install -y -q firewalld tcpdump traceroute bind-utils nmap-ncat nftables 2>&1 | tail -2
systemctl enable firewalld 2>/dev/null
rpm -q NetworkManager firewalld tcpdump systemd; cat /etc/rocky-release; cat /etc/machine-id
sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &
