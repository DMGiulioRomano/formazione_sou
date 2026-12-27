# ingenua: fstab giusta, ma noatime vale solo dal prossimo avvio
echo "UUID=$(findmnt -no UUID /srv/archivio) /srv/archivio xfs noatime 0 0" >>/etc/fstab; systemctl daemon-reload; findmnt --verify; findmnt /srv/archivio
