# Lezione 05 da studente: 05 4 con riavvio non incluso, pulizia, comandi citati.
prepara 05 4 | tail -3; vgs; vgs --devicesfile ""; verifica 05 4 | tail -2
c=$(d3); lvmdevices --adddev $c; vgs; lvs -o +lv_attr vgvecchio; vgchange -ay vgvecchio; echo "LABEL=$(blkid -s LABEL -o value /dev/vgvecchio/lvdati) /srv/archivio $(blkid -s TYPE -o value /dev/vgvecchio/lvdati) defaults 0 0" >>/etc/fstab; systemctl daemon-reload; mkdir -p /srv/archivio; mount /srv/archivio; verifica 05 4 --dettagli | grep -v '^  ok'
titolo pulizia; prepara 05 pulizia | tail -3; lsblk; systemctl list-units 'lab-occupa-*' --plain --no-legend
for u in $(systemctl list-units 'lab-occupa-*' --plain --no-legend | awk '{print $1}'); do systemctl stop $u; done; umount /srv/db /srv/archivio; sed -i '\| /srv/db |d; \| /srv/archivio |d' /etc/fstab; systemctl daemon-reload
vgremove -y vgdati vgvecchio; for p in $(pvs --noheadings -o pv_name -S vg_name='' | tr -d ' '); do pvremove $p; lvmdevices --deldev $p; done; for x in $(d1) $(d2) $(d3); do wipefs -a $x >/dev/null; done; lvmdevices; verifica 05 pulizia --dettagli | grep -v '^  ok'
prepara azzera | tail -3; ls /etc/lvm/archive | wc -l
