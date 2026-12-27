# giusta e diversa: vgimportdevices, montaggio per /dev/mapper con l'unità di systemd
vgimportdevices vgvecchio; vgchange -ay vgvecchio; echo "/dev/mapper/vgvecchio-lvdati /srv/archivio $(blkid -s TYPE -o value /dev/vgvecchio/lvdati) defaults 0 0" >>/etc/fstab; systemctl daemon-reload; mkdir -p /srv/archivio; systemctl start srv-archivio.mount; findmnt /srv/archivio
