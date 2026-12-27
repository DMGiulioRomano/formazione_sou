# bbce48a: la fotografia di firewalld e di crond interrotta a metà (kill -9), poi il giro dopo.
mkdir -p /root/finti; F=/root/finti
finto() { # COMANDO, ARGOMENTI che fanno uccidere il padre
 printf '#!/bin/bash\n[[ "$*" == "%s"* ]] && { kill -9 $PPID; sleep 1; exit 1; }\nexec /usr/bin/%s "$@"\n' "$2" "$1" >$F/$1; chmod +x $F/$1; }
for k in $V/prima-bbce48a/prepara.sh $K/prepara.sh; do titolo "fotografia interrotta: ${k%/prepara.sh}"
 rm -rf /var/lib/lab-linux/base/web /var/lib/lab-linux/base/servizi; $K/prepara.sh azzera >/dev/null 2>&1; rm -rf /var/lib/lab-linux/base/web /var/lib/lab-linux/base/servizi
 systemctl enable -q --now firewalld crond; systemctl is-enabled firewalld crond | paste -sd' '
 finto systemctl "is-enabled firewalld"; PATH=$F:$PATH $k 10 1 >/dev/null 2>&1 </dev/null; echo "interrotto: $?"; ls -d /var/lib/lab-linux/base/web/* ; head /var/lib/lab-linux/base/web/firewalld*/{abilitato,attivo} 2>/dev/null; rm -f $F/*
 finto systemctl "is-active crond"; PATH=$F:$PATH $k 09 2 >/dev/null 2>&1 </dev/null; echo "interrotto: $?"; ls -d /var/lib/lab-linux/base/servizi*/* ; rm -f $F/*
 $k 10 1 >/tmp/x 2>&1 </dev/null; echo "10 1: $?"; $k azzera >/tmp/x 2>&1 </dev/null; echo "azzera: $?"; tail -5 /tmp/x; systemctl is-enabled firewalld crond httpd | paste -sd' '; systemctl is-active firewalld crond httpd | paste -sd' '; ls /var/lib/lab-linux/base/web /var/lib/lab-linux/base/servizi
done
titolo "PR: lo spegnimento durante la fotografia lascia una cartella .nuova: il giro dopo la rifa?"
rm -rf /var/lib/lab-linux/base/servizi; mkdir -p /var/lib/lab-linux/base/servizi.nuova; echo spazzatura >/var/lib/lab-linux/base/servizi.nuova/crond.locali; prepara 09 2 | tail -1; cat /var/lib/lab-linux/base/servizi/crond.locali; ls /var/lib/lab-linux/base
