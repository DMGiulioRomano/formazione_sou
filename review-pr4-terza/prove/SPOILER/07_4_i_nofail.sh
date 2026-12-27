# ingenua: nofail, la riga resta sbagliata nel principio
u=$(blkid -L DATI | xargs blkid -s UUID -o value); sed -i "s|^UUID=[^ ]*  /srv/dati  xfs  defaults|UUID=$u /srv/dati xfs defaults,nofail|" /etc/fstab; systemctl daemon-reload
