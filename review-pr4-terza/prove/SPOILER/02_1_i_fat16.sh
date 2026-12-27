# ingenua: mkfs.vfat sceglie da sé (FAT16), riserva predefinita
d=$(lsblk -dnpo NAME,SERIAL | awk "/1111/{print \$1}"); mkfs.xfs -q -f -L APPDATI ${d}1; mkfs.ext4 -q -L LOG ${d}2; mkfs.vfat -n SCAMBIO ${d}3; blkid ${d}3
