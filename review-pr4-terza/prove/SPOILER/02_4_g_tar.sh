# giusta: ext4 ristretto con resize2fs, XFS rifatto da una copia con tar
set -e; d=$(lsblk -dnpo NAME,SERIAL | awk "/1111/{print \$1}")
umount /srv/log; e2fsck -f -y ${d}1 >/dev/null; resize2fs ${d}1 600M
tar -C /srv/indici --xattrs --acls -cpf /root/indici.tar .; umount /srv/indici
echo ",1228800" | sfdisk -q -N 1 $d; echo ",1024000" | sfdisk -q -N 2 $d; udevadm settle
wipefs -q -a ${d}2; mkfs.xfs -q -L INDICI ${d}2; mount ${d}1 /srv/log; mount ${d}2 /srv/indici; tar -C /srv/indici --xattrs --acls -xpf /root/indici.tar; lsblk -f $d
