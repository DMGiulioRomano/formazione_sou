# giusta: fallocate su XFS, umask
umask 077; fallocate -l 256M /srv/dati/swapfile; mkswap /srv/dati/swapfile; echo "/srv/dati/swapfile none swap pri=5 0 0" >>/etc/fstab; systemctl daemon-reload; swapon -a; swapon --show
