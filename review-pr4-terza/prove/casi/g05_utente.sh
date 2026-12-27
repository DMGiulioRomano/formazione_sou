titolo "nella VM c'è già un utente marco (lo stagista si chiama così)"
useradd -m marco; echo 'cosa mia' >/home/marco/x; zitto $K/prepara.sh 01 3; findmnt /srv/archivio; prepara 03 4 | tail -4; lsblk -no NAME,FSTYPE $(d2) $(d1); getent passwd marco anna luca; prepara stato | tail -2
prepara 10 2 | tail -4; userdel -r marco; getent passwd anna luca; prepara azzera | tail -5; getent passwd anna luca; getent group sviluppo
titolo "cartelle dell'utente con i nomi dei punti del kit, già sul disco di sistema"
mkdir -p /srv/progetti /srv/dati /srv/www /srv/web /srv/app; echo a >/srv/progetti/mio; echo b >/srv/dati/mio; echo c >/srv/www/mio; chown pino:pino /srv/progetti /srv/app; chmod 755 /srv/progetti; ls -ldZ /srv/*
zitto $K/prepara.sh 03 4; ls -ld /srv/*; zitto $K/prepara.sh azzera; ls -ldZ /srv/*; cat /srv/*/mio
titolo "Ctrl-C a metà di 03 4, poi dischi --rifai"
$K/prepara.sh 03 4 >/tmp/x 2>&1 </dev/null & p=$!; for ((i=0;i<200;i++)); do getent passwd marco >/dev/null && break; sleep 0.2; done; kill -INT $p; sleep 0.2; kill -TERM $p; wait $p; echo "interrotto: $?"; getent passwd anna luca marco; cat /var/lib/lab-linux/corrente
prepara dischi --rifai --seriali=VB11111111-aaaa1111,VB22222222-bbbb2222,VB33333333-cccc3333 | tail -4; prepara azzera | tail -5; getent passwd anna luca marco; getent group sviluppo; prepara 03 4 | tail -3; getent passwd marco
