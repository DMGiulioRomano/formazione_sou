#!/bin/bash
# Porta l'immagine cloud allo stato di una installazione da ISO, poi i pacchetti di «Preparare la macchina».
set -x
V=$1 P=$2
growpart /dev/sda 4; pvresize /dev/sda4
lvmdevices --adddev /dev/sda4
lvcreate -y -q -L 1G -n swap rocky && mkswap /dev/rocky/swap && echo '/dev/mapper/rocky-swap none swap defaults 0 0' >>/etc/fstab
lvextend -r -l +100%FREE rocky/lvroot
systemctl daemon-reload; swapon -a
hostnamectl hostname lab-rocky
sed -i 's/^mirrorlist=/#&/; s|^#\?baseurl=.*contentdir/\$releasever|baseurl=https://dl.rockylinux.org/'"$P"'|' /etc/yum.repos.d/rocky*.repo
grep -h baseurl /etc/yum.repos.d/rocky.repo | head -3
echo "proxy=http://10.0.2.2:${3}" >>/etc/dnf/dnf.conf
time dnf install -y -q --setopt=install_weak_deps=True parted gdisk cloud-utils-growpart jq dosfstools xfsprogs e2fsprogs lvm2 psmisc httpd firewalld policycoreutils-python-utils setroubleshoot-server setools-console git man-db man-pages
echo "dnf=$?"
rpm -q httpd firewalld setools-console man-db git kernel
touch /etc/cloud/cloud-init.disabled
