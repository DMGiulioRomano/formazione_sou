# ingenua: la cartella è di luca
u=$(blkid -L PROGETTI | xargs blkid -s UUID -o value); echo "UUID=$u /srv/progetti xfs nodev,nosuid 0 0" >>/etc/fstab; systemctl daemon-reload; mount -a; chown luca:sviluppo /srv/progetti; chmod 3770 /srv/progetti
