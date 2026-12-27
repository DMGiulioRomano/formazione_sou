# ingenua: pvremove ma il disco resta nel file dei dispositivi
a=$(lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}') c=$(lsblk -dnpo NAME,SERIAL | awk '/3333/{print $1}'); vgextend -y vgdati $c; pvmove $a; vgreduce vgdati $a; pvremove $a; grep 1111 /etc/lvm/devices/system.devices
