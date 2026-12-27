# giusta: vgextend, pvmove -n, vgreduce, pvremove, lvmdevices
a=$(lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}') c=$(lsblk -dnpo NAME,SERIAL | awk '/3333/{print $1}'); vgextend -y vgdati $c; pvmove -n lvdb $a $c; vgreduce vgdati $a; pvremove $a; lvmdevices --deldev $a; pvs
