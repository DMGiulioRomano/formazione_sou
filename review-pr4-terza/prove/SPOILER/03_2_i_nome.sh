# ingenua: il nome del dispositivo di oggi
p=$(blkid -L DATI); umount /srv/dati; sed -i "s|^/dev/sd[^ ]* *\(/srv/dati\)|$p \1|" /etc/fstab; systemctl daemon-reload; mount /srv/dati; findmnt /srv/dati
