# ingenua: solo nofail, aspetta 90 secondi
echo "UUID=$(blkid -s UUID -o value $(blkid -L BACKUP)) /srv/backup ext4 defaults,nofail 0 2" >>/etc/fstab; mkdir -p /srv/backup; systemctl daemon-reload; mount /srv/backup; findmnt --verify; findmnt /srv/backup
