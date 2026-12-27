b=$(findmnt -no SOURCE /boot); e=$(findmnt -no SOURCE /boot/efi); cp /etc/fstab /root/fstab.ok; sync
for v in prima-6d63fd1 PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 titolo "$v: /boot copiata con dd su D1"
 dd if=$b of=$(d1) bs=4M status=none conv=fsync; udevadm settle; blkid -c /dev/null | grep "$(blkid -s UUID -o value $b)"
 prepara azzera; diff /root/fstab.ok /etc/fstab && echo "fstab intatto"; cp /root/fstab.ok /etc/fstab; done
titolo "PR: la riga di /boot ritoccata dopo l'inventario (opzione aggiunta), poi dd"
sed -i '/ \/boot xfs /s/defaults/defaults,nodev/' /etc/fstab; systemctl daemon-reload; cp /etc/fstab /root/fstab.nodev; grep /boot /etc/fstab
dd if=$b of=$(d1) bs=4M status=none conv=fsync; udevadm settle
prepara azzera; diff /root/fstab.nodev /etc/fstab && echo "fstab intatto"; cp /root/fstab.nodev /etc/fstab
titolo "PR: lo stesso con prepara 01 1"
dd if=$b of=$(d1) bs=4M status=none conv=fsync; udevadm settle; prepara 01 1 | head -12; diff /root/fstab.nodev /etc/fstab && echo "fstab intatto"
