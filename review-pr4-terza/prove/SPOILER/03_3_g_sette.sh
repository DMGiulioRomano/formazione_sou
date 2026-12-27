# giusta: nofail e 7 secondi, montato da systemd
echo "UUID=$(blkid -s UUID -o value $(blkid -L BACKUP)) /srv/backup ext4 defaults,nofail,x-systemd.device-timeout=7s 0 2" >>/etc/fstab; mkdir -p /srv/backup; systemctl daemon-reload; systemctl start srv-backup.mount; findmnt --verify; findmnt /srv/backup
