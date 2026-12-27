# giusta: per etichetta, montato da systemd
umount /srv/dati; sed -i 's|^/dev/sd[^ ]* *\(/srv/dati\)|LABEL=DATI \1|' /etc/fstab; systemctl daemon-reload; systemctl start srv-dati.mount; findmnt --verify; findmnt /srv/dati
