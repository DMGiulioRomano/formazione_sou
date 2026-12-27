# Cartelle dell'utente con i nomi dei punti del kit, presenti già all'inventario.
mkdir -p /srv/progetti /srv/dati /srv/web /srv/app; echo a >/srv/progetti/mio; chown pino:pino /srv/progetti /srv/app; chmod 755 /srv/progetti; zitto $K/prepara.sh dischi --rifai --seriali=VB11111111-aaaa1111,VB22222222-bbbb2222,VB33333333-cccc3333
ls -ldn /srv/*; cat /var/lib/lab-linux/base/punti; zitto $K/prepara.sh 03 4; ls -ldn /srv/progetti; prepara azzera | tail -4; ls -ldn /srv/*; cat /srv/progetti/mio
