# ingenua: solo la partizione, il filesystem resta da 1 GiB
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); growpart $d 1; lsblk $d; df -h /srv/app
