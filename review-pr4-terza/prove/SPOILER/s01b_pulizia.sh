# Pulizia della 01, con un'attesa fra la cancellazione delle firme e la rilettura; poi l'indice di man.
zitto $K/prepara.sh 01 pulizia; systemctl stop lab-occupa-archivio; umount /srv/archivio
for x in $(d1) $(d2) $(d3); do for p in $(lsblk -nrpo NAME $x | tail -n +2); do wipefs -qa $p; done; wipefs -qa $x; udevadm settle; sleep 2; blockdev --rereadpt $x; done
verifica 01 pulizia --dettagli | grep -v '^  ok'
systemctl start man-db-cache-update; for x in partition xfs kernel grub; do echo "== man -k $x"; man -k $x 2>&1 | grep -E 'sfdisk|xfs_growfs|grubby|nothing' | cut -c1-95; done
