for v in prima-4de1cf7 PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 titolo "$v: VG esportato"
 zitto $KIT/prepara.sh 05 2; umount /srv/db 2>/dev/null; systemctl stop lab-occupa-db; umount /srv/db; vgchange -an vgdati; vgexport vgdati; vgs -o vg_name,vg_attr
 prepara azzera; pvs; zitto $K/prepara.sh azzera; done
for v in prima-a6c0c1f PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 titolo "$v: riga di fstab senza dispositivo, su un punto del kit"
 cp /etc/fstab /root/fstab.ok; echo '/dev/vgx/lvx /srv/dati xfs defaults,nofail 0 0' >>/etc/fstab
 prepara azzera | tail -5; grep vgx /etc/fstab; cp /root/fstab.ok /etc/fstab; done
for v in prima-4d64338 PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 titolo "$v: swap /dev/VG/LV e /dev/mapper/VG-LV in fstab"
 pvcreate -q -y $(d1); vgcreate -q vgs $(d1); lvcreate -q -y -L 200M -n sw vgs; lvcreate -q -y -L 200M -n sw2 vgs; mkswap /dev/vgs/sw >/dev/null; mkswap /dev/vgs/sw2 >/dev/null
 echo '/dev/vgs/sw none swap defaults 0 0' >>/etc/fstab;echo '/dev/mapper/vgs-sw2 none swap defaults 0 0' >>/etc/fstab; echo "/dev/disk/by-id/$(ls /dev/disk/by-id | grep ata.*2222 | head -1) none swap defaults,nofail 0 0" >>/etc/fstab; swapon -a
 prepara azzera; tail -4 /etc/fstab; swapon --show; cp /root/fstab.ok /etc/fstab; done
titolo "PR: swap /dev/VG/LV con il VG spento (i nomi non ci sono)"
KIT=$K; pvcreate -q -y $(d1); vgcreate -q vgs $(d1); lvcreate -q -y -L 200M -n sw vgs; mkswap /dev/vgs/sw >/dev/null; echo '/dev/vgs/sw none swap defaults 0 0' >>/etc/fstab; vgchange -an vgs
prepara azzera; tail -2 /etc/fstab; cp /root/fstab.ok /etc/fstab; systemctl daemon-reload
