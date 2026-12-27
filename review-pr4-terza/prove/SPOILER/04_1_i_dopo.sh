# ingenua: accesa a mano, fstab senza priorità
d=$(lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}'); echo ',512M,S' | sfdisk --append --no-reread $d; partx -u $d; udevadm settle; mkswap ${d}2; swapon -p 10 ${d}2; echo "UUID=$(blkid -s UUID -o value ${d}2) none swap defaults 0 0" >>/etc/fstab; systemctl daemon-reload
