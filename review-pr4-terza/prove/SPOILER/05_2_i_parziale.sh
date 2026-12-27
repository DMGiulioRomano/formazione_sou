# ingenua: il filesystem cresce solo in parte (711a424)
b=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); vgextend -y vgdati $b; lvextend -L 3G vgdati/lvdb; xfs_growfs -D $((2900 * 256)) /srv/db
