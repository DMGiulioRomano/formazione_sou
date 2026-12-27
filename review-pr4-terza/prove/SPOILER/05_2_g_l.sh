# giusta: extent contati a mano, poi xfs_growfs
b=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); pvcreate -y $b; vgextend vgdati $b; e=$(vgs --noheadings --units b --nosuffix -o vg_extent_size vgdati); lvresize -l $((3221225472 / e)) /dev/mapper/vgdati-lvdb; xfs_growfs /srv/db
