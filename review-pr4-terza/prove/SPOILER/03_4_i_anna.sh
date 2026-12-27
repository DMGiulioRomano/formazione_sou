# ingenua: la cartella è di anna (b0afe31)
u=$(blkid -L PROGETTI | xargs blkid -s UUID -o value); echo "UUID=$u /srv/progetti xfs nodev,nosuid 0 0" >>/etc/fstab; systemctl daemon-reload; mount -a; chown anna:sviluppo /srv/progetti; chmod 3770 /srv/progetti
