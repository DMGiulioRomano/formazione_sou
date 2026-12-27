# giusta: 1% messo dopo con tune2fs, FAT32 forzata
d=$(lsblk -dnpo NAME,SERIAL | awk "/1111/{print \$1}"); mkfs.xfs -q -f -L APPDATI ${d}1; mkfs.ext4 -q -L LOG ${d}2; tune2fs -m 1 ${d}2; mkfs.fat -F 32 -n SCAMBIO ${d}3; lsblk -f $d
