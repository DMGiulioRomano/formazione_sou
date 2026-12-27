# giusta: sgdisk su disco in uso, poi partprobe
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); sgdisk -n 2:0:+1G -c 2:indici -t 2:8300 $d; partprobe $d; lsblk $d
