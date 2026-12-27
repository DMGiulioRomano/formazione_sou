# ingenua: solo il LV
b=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); vgextend -y vgdati $b; lvextend -L 3G vgdati/lvdb
