#!/bin/bash
# Gira da root nella VM: porta l'immagine cloud allo stato di una installazione da ISO e installa
# i pacchetti di «Preparare la macchina» (00-percorso-linux.md). Uso: prepara-rocky.sh PORTA_DEL_PROXY
set -euxo pipefail
pv=$(pvs --noheadings -o pv_name -S vg_name=rocky | tr -d ' ')
disco=/dev/$(lsblk -dno PKNAME "$pv")
growpart "$disco" "$(cat /sys/class/block/"${pv#/dev/}"/partition)" || [ $? = 1 ]  # 1: già cresciuta
pvresize "$pv"
lvmdevices --adddev "$pv"
if ! lvs rocky/swap; then
    lvcreate -y -q -L 1G -n swap rocky
    mkswap /dev/rocky/swap
    echo '/dev/mapper/rocky-swap none swap defaults 0 0' >>/etc/fstab
fi
lvextend -r -l +100%FREE "$(findmnt -no SOURCE /)" || true  # esce con errore se non c'è più spazio
systemctl daemon-reload
swapon -a
hostnamectl hostname lab-rocky
# Solo dl.rockylinux.org, in HTTPS: gli altri mirror non passano dal proxy.
sed -i 's|^mirrorlist=|#&|; s|^#baseurl=http://dl.rockylinux.org|baseurl=https://dl.rockylinux.org|' /etc/yum.repos.d/rocky*.repo
dnf install -y -q --setopt=proxy="http://10.0.2.2:$1" \
    parted gdisk cloud-utils-growpart jq dosfstools xfsprogs e2fsprogs lvm2 psmisc \
    httpd firewalld policycoreutils-python-utils setroubleshoot-server setools-console git
touch /etc/cloud/cloud-init.disabled
[ "$(systemctl is-enabled kdump || true)" = masked ]
sync
