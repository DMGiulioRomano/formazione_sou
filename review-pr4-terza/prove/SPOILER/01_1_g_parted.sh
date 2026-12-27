# giusta: parted in una riga, tipo predefinito
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); parted -s $d mklabel gpt mkpart dati-db 1MiB 1025MiB; sfdisk -d $d
