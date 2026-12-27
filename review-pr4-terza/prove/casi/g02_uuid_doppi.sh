# Il disco dell'utente (fuori dall'inventario) è una copia, fatta con dd, di un disco del kit: stessi UUID fissi.
sett() { sync; awk '{print "estraneo: settori scritti " $7}' /sys/block/$(basename $(d3))/stat; }
sed -i '/3333/d' /var/lib/lab-linux/bersagli
for s in "04 2" "03 2" "07 3" "08 2"; do titolo "copia del disco dello scenario $s, poi lo stesso scenario"
 zitto $K/prepara.sh $s; sync; case $s in "03 2") o=$(findfs LABEL=DATI);; "07 3") o=$(d2)1;; *) o=$(d1)1;; esac; o=/dev/$(lsblk -no PKNAME $o | head -1)
 echo "copio $o"; fsfreeze -f /srv/dati 2>/dev/null; dd if=$o of=$(d3) bs=4M status=none conv=fsync; fsfreeze -u /srv/dati 2>/dev/null; blockdev --rereadpt $(d3); udevadm settle; lsblk -no NAME,UUID,MOUNTPOINTS $(d1) $(d2) $(d3); ls -l /dev/disk/by-uuid | grep -v 'dm-\|sda'
 sett; prepara $s | tail -3; sett; findmnt -rn | grep srv; wipefs -qa $(d3)1; wipefs -qa $(d3); zitto $K/prepara.sh azzera; done
