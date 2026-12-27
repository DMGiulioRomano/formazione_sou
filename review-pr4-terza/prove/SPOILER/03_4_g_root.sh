# giusta: root:sviluppo 3770, montato con mount -a
u=$(blkid -L PROGETTI | xargs blkid -s UUID -o value); echo "UUID=$u /srv/progetti xfs nodev,nosuid 0 0" >>/etc/fstab; systemctl daemon-reload; mount -a; chown root:sviluppo /srv/progetti; chmod 3770 /srv/progetti; ls -ld /srv/progetti
