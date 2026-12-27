# Il clone di un disco del kit si ricollega dopo un azzera: niente righe in fstab, e lo scenario monta per UUID.
sett() { sync; awk '{print "estraneo: settori scritti " $7}' /sys/block/$(basename $(d3))/stat; }
stacca() { echo 1 >/sys/block/$(basename $(d3))/device/delete; sleep 1; }; attacca() { for h in /sys/class/scsi_host/host*/scan; do echo '- - -' >$h; done; sleep 4; udevadm settle; }
sed -i '/3333/d' /var/lib/lab-linux/bersagli
for s in ${G10:-"04 2" "07 3" "08 2"}; do titolo "clone del disco dello scenario $s, ricollegato dopo azzera"
 zitto $K/prepara.sh $s; sync; o=$(d1); [ "$s" = "07 3" ] && o=$(d2); dd if=$o of=$(d3) bs=4M status=none conv=fsync; blockdev --rereadpt $(d3); udevadm settle
 echo "solo-mio" >/tmp/segno; stacca; zitto $K/prepara.sh azzera; attacca; lsblk -no NAME,UUID $(d3)
 mkdir -p /mnt/c; mount -o nouuid $(d3)1 /mnt/c 2>/dev/null || mount $(d3)1 /mnt/c; find /mnt/c -type f | sort | xargs -d '\n' sha256sum >/tmp/prima; wc -l </tmp/prima; umount /mnt/c; sett
 for giro in 1 2 3; do prepara $s 2>&1 | tail -2 | cut -c1-200; findmnt -rn -o TARGET,SOURCE | grep srv; ls -l /dev/disk/by-uuid | grep -o '[0-9a-f-]* -> .*sd[bcd].*'; sett; done
 umount -A /srv/dati /srv/indici 2>/dev/null; mount -o nouuid $(d3)1 /mnt/c 2>/dev/null || mount $(d3)1 /mnt/c; sha256sum -c /tmp/prima 2>&1 | grep -vc ': OK$'; umount /mnt/c; prepara azzera | tail -3; wipefs -qa $(d3)1; wipefs -qa $(d3); done
