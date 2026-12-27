# ingenua: rifà la tabella con parted mklabel (cambia i GUID)
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); parted -s $d mklabel gpt mkpart archivio 1MiB 513MiB mkpart indici 513MiB 1537MiB; partprobe $d
