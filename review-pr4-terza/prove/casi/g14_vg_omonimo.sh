# VG vgdati dell'utente su un disco fuori inventario: chi scrive i settori in più visti in g09, il kit o XFS?
D=$(d3); n=$(basename $D); sett() { sync; udevadm settle; echo "$1: settori scritti $(awk '{print $7}' /sys/block/$n/stat)"; }
sed -i '/3333/d' /var/lib/lab-linux/bersagli; pvcreate -q -y $D; vgcreate -q vgdati $D; lvcreate -q -y -L 512M -n lvdb vgdati; mkfs.xfs -q -L MIO /dev/vgdati/lvdb; mkdir -p /mnt/mio; mount /dev/vgdati/lvdb /mnt/mio; echo mio >/mnt/mio/f; sync; lvmdevices -y --deldev $D
titolo "controllo: montato in scrittura, senza lanciare il kit"; sett "subito"; sleep 45; sett "dopo 45 s"; sleep 45; sett "dopo 90 s"
titolo "montato in sola lettura, poi 05 2 e azzera"; mount -o remount,ro /mnt/mio; sett "prima"; sha256sum $D >/root/s1
$K/prepara.sh 05 2 </dev/null 2>&1 | tail -4; echo "uscita ${PIPESTATUS[0]}"; sett "dopo 05 2"; prepara azzera | tail -3; sett "dopo azzera"; findmnt -no TARGET,OPTIONS /mnt/mio | cut -c1-60
sha256sum $D | cmp - /root/s1 && echo "disco dell'utente identico"
