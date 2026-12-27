# ingenua: 2770 senza sticky
u=$(blkid -L PROGETTI | xargs blkid -s UUID -o value); echo "UUID=$u /srv/progetti xfs nodev,nosuid 0 0" >>/etc/fstab; systemctl daemon-reload; mount -a; chgrp sviluppo /srv/progetti; chmod 2770 /srv/progetti
