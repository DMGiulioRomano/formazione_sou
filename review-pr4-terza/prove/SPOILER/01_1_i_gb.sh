# ingenua: 1 GB decimale invece di 1 GiB
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); parted -s $d mklabel gpt mkpart dati-db 1MiB 1GB
