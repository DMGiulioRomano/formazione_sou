#!/usr/bin/env bash
# SPOILER. Casi di partenza per guasti/07.sh sul mini-banco: SPOILER-casi07.sh <caso>...
# Ogni caso mette la Rocky in uno stato, lancia lo script senza rimettere a posto niente, e guarda come resta.
cd "$(dirname "$0")"; . ./SPOILER-m.sh
C=sito-prova; U=/etc/systemd/system
sitook() { ./blocchi.py "$KIT/studio/lezioni/networking/06-dns.md" 2 | T 'sudo() { "$@"; }; . /dev/stdin' > /dev/null 2>&1; }
# buono: la Rocky come alla fine della lezione 06
buono() { T "systemctl unmask $C sito 2>/dev/null; systemctl disable --now $C 2>/dev/null; rm -rf $U/$C.service* $U/sito.service.d; systemctl daemon-reload; pkill -9 -f '[h]ttp.server 80 ' ; systemctl enable --now firewalld 2>/dev/null; systemctl reset-failed"; sitook; T 'systemctl restart sito; for i in $(seq 20); do curl -s -o /dev/null http://192.168.20.20/ && break; sleep 1; done'; }
caso() { printf '\n=== %s  [%s]\n' "$*" "$(date +%T)"; }
riuscito() { G; stato7; }
c_disable() { caso "riparato con disable --now + start"; T "systemctl disable --now $C; systemctl start sito"; riuscito; }
c_rm() { caso "riparato: file tolto, daemon-reload"; T "systemctl stop $C; rm $U/$C.service; systemctl daemon-reload; systemctl start sito"; riuscito; }
c_rmvivo() { caso "file della copia tolto, senza daemon-reload né stop: il processo resta"; T "rm $U/$C.service"; riuscito; }
c_porta() { caso "copia su 8081"; T "sed -i 's/server 80 /server 8081 /; s,127.0.0.1/\$,127.0.0.1:8081/,' $U/$C.service; systemctl daemon-reload; systemctl restart $C; systemctl restart sito"; stato7; riuscito; }
c_zero() { caso "copia su 0.0.0.0"; T "sed -i 's/bind 127.0.0.1/bind 0.0.0.0/' $U/$C.service; systemctl daemon-reload; systemctl restart $C"; riuscito; }
c_uno() { caso "sito su 192.168.20.20"; T "sed -i 's/bind 0.0.0.0/bind 192.168.20.20/' $U/sito.service; systemctl daemon-reload; systemctl restart sito; sleep 6"; stato7; riuscito; }
c_kill() { caso "copia uccisa, sito avviato"; T "systemctl kill -s KILL $C; sleep 1; systemctl start sito"; riuscito; }
c_fw() { caso "firewalld fermato"; T "systemctl stop firewalld"; G; T "systemctl enable --now firewalld; firewall-cmd --permanent --add-service=http; firewall-cmd --reload"; riuscito; }
c_rmsito() { caso "sito.service cancellato"; T "systemctl disable --now sito; rm -f $U/sito.service; systemctl daemon-reload"; G; caso "rifatto «Il sito» come dice il messaggio"; ./blocchi.py "$KIT/studio/lezioni/networking/06-dns.md" 2 | T 'sudo() { "$@"; }; . /dev/stdin' 2>&1 | tail -4; riuscito; }
c_stop() { caso "sito congelato (passo 6 a metà)"; buono; T "systemctl kill -s STOP sito"; riuscito; }
c_mano() { caso "porta 80 presa da un processo a mano"; T "systemctl stop sito $C; nohup setsid python3 -m http.server 80 --directory /srv/sito > /dev/null 2>&1 < /dev/null & sleep 4"; riuscito; }
c_manosenza() { caso "come sopra, senza fuser"; T "mv /usr/sbin/fuser /usr/sbin/fuser.no; systemctl stop sito $C; nohup setsid python3 -m http.server 80 --directory /srv/sito > /dev/null 2>&1 < /dev/null & sleep 4"; riuscito; T 'mv /usr/sbin/fuser.no /usr/sbin/fuser'; }
c_mask() { caso "sito mascherato (file tolto e mask)"; T "systemctl stop $C; rm -f $U/sito.service; systemctl mask sito"; riuscito; }
c_masca() { caso "copia mascherata"; T "systemctl stop $C; rm -f $U/$C.service; systemctl daemon-reload; systemctl mask $C; systemctl start sito"; riuscito; }
c_edit() { caso "drop-in su sito e sulla copia"; T "mkdir -p $U/sito.service.d $U/$C.service.d; printf '[Unit]\nConflicts=$C.service\n' > $U/sito.service.d/override.conf; printf '[Unit]\nAfter=sito.service\n' > $U/$C.service.d/override.conf; systemctl daemon-reload; systemctl start sito"; stato7; riuscito; }
c_attr() { caso "chattr +i su sito.service e sulla copia"; T "systemctl disable --now $C; systemctl start sito; chattr +i $U/sito.service $U/$C.service"; riuscito; }
c_buco() { caso "buco nero rimasto sul router (passo 7 a metà)"; buono; ip netns exec $N ip route add blackhole 192.168.20.20; G; echo "dal router: $(ip netns exec $N curl -sS -m 5 http://192.168.20.20/ 2>&1)"; ip netns exec $N ip route del blackhole 192.168.20.20; echo "tolto il buco: $(ip netns exec $N curl -sS -m 5 http://192.168.20.20/ 2>&1)"; }
c_utente() { caso "porta 80 di un servizio dell'utente (user@)"; T "systemctl stop sito $C; sysctl -qw net.ipv4.ip_unprivileged_port_start=80; loginctl enable-linger remoto; sleep 3; sudo -u remoto XDG_RUNTIME_DIR=/run/user/\$(id -u remoto) systemd-run --user python3 -m http.server 80 --directory /srv/sito; sleep 5; ss -H -tlnp 'sport = :80'"; riuscito; T "loginctl disable-linger remoto; sysctl -qw net.ipv4.ip_unprivileged_port_start=1024"; }
for c in "$@"; do [ "$c" = buono ] && { buono; continue; }; "c_$c"; done; echo "FINE [$(date +%T)]"
