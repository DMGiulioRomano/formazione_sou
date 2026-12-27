# Copia del PV di sistema su un disco dedicato (stesso UUID di PV e VG), e un VG dell'utente con lo stesso nome di quello del kit.
sett() { sync; awk '{print "estraneo: settori scritti " $7}' /sys/block/$(basename $(d3))/stat; }
s=$(pvs --noheadings -o pv_name -S vg_name=rocky | tr -d ' '); cat /etc/lvm/devices/system.devices | grep -v '^#' >/root/dev.prima; cat /root/dev.prima
titolo "copia dei primi 200 MiB del PV di sistema ($s) su D1, e D1 aggiunto al file dei dispositivi"
dd if=$s of=$(d1) bs=1M count=200 conv=fsync status=none; udevadm settle; lvmdevices --adddev $(d1); pvs --devicesfile "" 2>&1 | tail -4
prepara azzera; grep -v '^#' /etc/lvm/devices/system.devices | diff /root/dev.prima - && echo "file dei dispositivi intatto"; vgs; blkid $(d1); prepara 05 1 | tail -2; vgs
prepara azzera | tail -3
titolo "VG vgdati dell'utente su un disco fuori inventario, non nel file dei dispositivi, montato"
sed -i '/3333/d' /var/lib/lab-linux/bersagli; pvcreate -q -y $(d3); vgcreate -q vgdati $(d3); lvcreate -q -y -L 512M -n lvdb vgdati; mkfs.xfs -q -L MIO /dev/vgdati/lvdb; mkdir -p /mnt/mio; mount /dev/vgdati/lvdb /mnt/mio; echo mio >/mnt/mio/f; sync; lvmdevices -y --deldev $(d3); vgs; sett
prepara 05 2 | tail -5; ls -l /dev/vgdati/ /dev/mapper/ | tail -8; findmnt /srv/db; findmnt /mnt/mio; sett
prepara azzera; findmnt /mnt/mio; cat /mnt/mio/f; sett; blkid $(d3); vgs --devicesfile "" 2>&1
