# ingenua: file sparso con truncate
truncate -s 256M /srv/dati/swapfile; chmod 600 /srv/dati/swapfile; mkswap /srv/dati/swapfile; swapon -p 5 /srv/dati/swapfile; echo "/srv/dati/swapfile none swap pri=5 0 0" >>/etc/fstab; systemctl daemon-reload
