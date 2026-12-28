#!/usr/bin/env bash
# Dall'immagine ufficiale «basic» di Arch alla lab-arch del laboratorio di installazione:
# utente remoto, niente sudo (si usa su -), systemd-networkd con il solo 20-wired.network.
# Gira in un chroot sul disco dell'immagine; $1 è la chiave pubblica del banco.
set -e
echo arch-lab > /etc/hostname
useradd -m -s /bin/bash remoto; echo 'remoto:remoto' | chpasswd; echo 'root:root' | chpasswd
for u in root home/remoto; do mkdir -p /$u/.ssh; echo "$1" > /$u/.ssh/authorized_keys; chmod 700 /$u/.ssh; done; chown -R remoto:remoto /home/remoto/.ssh
ls /etc/systemd/network; rm -f /etc/systemd/network/*
printf '[Match]\nName=en*\n\n[Network]\nDHCP=yes\n' > /etc/systemd/network/20-wired.network
echo 'Server = http://geo.mirror.pkgbuild.com/$repo/os/$arch' > /etc/pacman.d/mirrorlist
systemctl disable reflector-init reflector systemd-time-wait-sync pacman-init 2>/dev/null || true
systemctl enable systemd-networkd systemd-resolved sshd 2>/dev/null
ls -l /etc/resolv.conf; systemctl list-unit-files --state=enabled --no-pager --no-legend | awk '{printf $1" "}'; echo
pacman -Q | grep -E '^(systemd|openssh|tcpdump|dhcpcd|sudo|linux|iproute2|bind|nmap) '
grep -v '^#' /etc/ssh/sshd_config.d/* /etc/ssh/sshd_config | grep -iE 'password|root' || true
pacman -Rns --noconfirm sudo >/dev/null 2>&1 && echo "sudo tolto" || true
[ -s /etc/machine-id ] && ! grep -q uninit /etc/machine-id || { rm -f /etc/machine-id; systemd-machine-id-setup; }
ssh-keygen -A; pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1; cat /etc/machine-id
# L'immagine spegne i nomi prevedibili delle schede; l'installazione del laboratorio no
sed -i 's/ *net\.ifnames=0//' /etc/default/grub /boot/grub/grub.cfg; ! grep -rn ifnames /etc/default/grub /boot/grub/grub.cfg
