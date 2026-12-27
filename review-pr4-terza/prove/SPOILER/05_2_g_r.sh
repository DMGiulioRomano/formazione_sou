# giusta: lvextend -r a una dimensione assoluta
b=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); vgextend -y vgdati $b; lvextend -r -L 3G vgdati/lvdb
