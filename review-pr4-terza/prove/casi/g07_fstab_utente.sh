# La riga dell'utente su un punto del kit (/srv/backup, disco USB nofail oggi scollegato), presente già all'inventario.
U=11112222-3333-4444-5555-666677778888; R="UUID=$U /srv/backup xfs defaults,nofail,x-systemd.device-timeout=10 0 0"
echo "$R" >>/etc/fstab; systemctl daemon-reload; cp /etc/fstab /root/fstab.mio
zitto $K/prepara.sh dischi --rifai --seriali=VB11111111-aaaa1111,VB22222222-bbbb2222,VB33333333-cccc3333; grep -c backup /var/lib/lab-linux/base/fstab
for KIT in $K $V/proposte; do [ -d "$KIT" ] || continue; titolo "$KIT"; cp /root/fstab.mio /etc/fstab; systemctl daemon-reload
prepara 01 1 | head -14; grep backup /etc/fstab || echo "RIGA DELL'UTENTE TOLTA"; prepara azzera | tail -6; done
