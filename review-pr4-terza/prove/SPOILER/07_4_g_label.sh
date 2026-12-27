# giusta: riga corretta con l'etichetta, prima del riavvio
sed -i 's|^UUID=[^ ]*  /srv/dati|LABEL=DATI /srv/dati|' /etc/fstab; systemctl daemon-reload; findmnt --verify | tail -2
