# giusta: tipo auto, UUID fra virgolette, noatime applicata con un remount
echo "UUID=\"$(findmnt -no UUID /srv/archivio)\" /srv/archivio auto rw,noatime 0 0" >>/etc/fstab; mount -o remount /srv/archivio; systemctl daemon-reload; findmnt --verify; findmnt /srv/archivio
