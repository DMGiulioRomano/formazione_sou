# Inventario con D1 e D2 soli: il terzo disco (…3333) è dell'utente. Su di lui non si deve scrivere un settore.
sett() { sync; awk '{print "estraneo: settori scritti " $7}' /sys/block/$(basename $(d3))/stat; }
sed -i '/3333/d' /var/lib/lab-linux/bersagli; cat /var/lib/lab-linux/bersagli; cp /etc/fstab /root/fstab.ok
rimetti() { cp /root/fstab.ok /etc/fstab; systemctl daemon-reload; }
titolo "VG a cavallo di D1 e del disco dell'utente"
pvcreate -q -y $(d1) $(d3); vgcreate -q vgmio $(d1) $(d3); lvcreate -q -y -L 3G -n dati vgmio; sett
prepara azzera; prepara 01 1 | tail -3; verifica 01 1 | tail -2; sett; vgs vgmio
titolo "lo stesso, con il disco dell'utente staccato"
vgchange -q -an vgmio; echo 1 >/sys/block/$(basename $(d3))/device/delete; sleep 1; lsblk -dno NAME,SERIAL; prepara azzera; prepara 01 1 | tail -3
for h in /sys/class/scsi_host/host*/scan; do echo '- - -' >$h; done; sleep 4; udevadm settle; lsblk -dno NAME,SERIAL; vgs vgmio
titolo "VG solo sul disco dell'utente, con un LV montato a mano su /srv/dati e una swap dentro"
vgremove -q -ff -y vgmio; pvremove -q -y $(d1) $(d3); vgcreate -q vgsuo $(d3); lvcreate -q -y -L 1G -n dati vgsuo; lvcreate -q -y -L 128M -n sw vgsuo; mkfs.xfs -q /dev/vgsuo/dati; mkswap /dev/vgsuo/sw >/dev/null; swapon /dev/vgsuo/sw
mkdir -p /srv/dati; mount /dev/vgsuo/dati /srv/dati; echo mio >/srv/dati/mio.txt; sync; sett
prepara azzera; findmnt /srv/dati; swapon --show; cat /srv/dati/mio.txt; sett
titolo "e ora uno scenario che monta su /srv/dati (04 3)"
prepara 04 3 | tail -2; findmnt /srv/dati; sett; ls /srv/dati | head; prepara azzera | tail -3;  findmnt /srv/dati; cat /srv/dati/mio.txt; sett
