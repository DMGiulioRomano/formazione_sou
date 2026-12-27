# giusta: sgdisk
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); sgdisk -n 1:0:+1G -c 1:dati-db -t 1:8300 $d
