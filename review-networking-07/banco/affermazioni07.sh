#!/usr/bin/env bash
# affermazioni07.sh <prova>...: le frasi della lezione 07 che nessun riquadro prova, sul banco intero a VM accese.
cd "$(dirname "$0")"; . ./amb.sh
t() { printf '\n== %s\n' "$*"; }
ar() { $S remoto@192.168.56.10 "$@" 2>&1; }
tre3() { local i; for i in 1 2 3; do ar "$1"; sleep ${2:-3}; done; }
ritmo() { t "ritmo dei SYN dalla Arch e dalla Rocky, con il buco nero (20 s)"; D 'sudo ip route add blackhole 192.168.20.20; sudo ip route add blackhole 192.168.10.10; sudo timeout 24 tcpdump -tt -n -i any "tcp[tcpflags] & tcp-syn != 0 and (port 80 or port 81)" 2>/dev/null' > $LAV/ritmo & sleep 3; ar 'timeout 20 ncat -w 60 192.168.20.20 80 < /dev/null' & R 'timeout 20 ncat -w 60 192.168.10.10 81 < /dev/null' & wait; D 'sudo ip route del blackhole 192.168.20.20; sudo ip route del blackhole 192.168.10.10'; awk '{print $3, $1, $5, $7}' $LAV/ritmo | grep ' ' ; }
attese() { t "senza -w e -m: ncat e curl"; D 'sudo ip route add blackhole 192.168.20.20'; ar 'time ncat -v 192.168.20.20 80 < /dev/null' & ar 'time curl -sS http://192.168.20.20/' & wait; D 'sudo ip route del blackhole 192.168.20.20'; }
raffica() { t "dieci rifiuti del firewall di fila, dalla Arch"; ar 'for i in $(seq 10); do s=$(date +%s%N); ncat -w 5 192.168.20.20 9999 < /dev/null 2>&1 | tr "\n" " "; echo "$(( ($(date +%s%N)-s)/1000000 )) ms"; done'; }
stessarete() { t "stessa rete, macchina che non c'è: dal router verso .99"; D 'sudo timeout 9 tcpdump -n -l -i enp0s10 "host 192.168.20.99 or icmp" 2>/dev/null & sleep 2; time ncat -v -w 5 192.168.20.99 8080 < /dev/null; echo "codice $?"; wait'; }
duesocket() { t "due programmi sulla stessa porta, indirizzi diversi (Rocky)"; R 'nc -lk 127.0.0.1 8080 & nc -lk 192.168.20.20 8080 & sleep 2; sudo ss -H -tlnp "sport = :8080"; pkill -x nc; nc -lk 127.0.0.1 8080 & sleep 1; nc -l 0.0.0.0 8080 < /dev/null; echo "codice $?"; pkill -x nc'; }
stella() { t "un programma su :: (Rocky): cosa scrive ss, e chi entra"; R 'python3 -m http.server 8082 --bind :: --directory /srv/sito > /dev/null 2>&1 & sleep 5; sudo ss -tlnp "sport = :8082"; curl -s http://127.0.0.1:8082/; curl -s http://192.168.20.20:8082/; pkill -f "[s]erver 8082"'; }
fila() { t "fila piena: sito congelato e sette connessioni"; R 'sudo systemctl kill -s STOP sito'; ar 'for i in $(seq 8); do (timeout 25 ncat -v -w 4 192.168.20.20 80 < <(sleep 20) 2>&1 | grep -v Version | sed "s/^/$i: /") & sleep 0.3; done; sleep 6; curl -sS -m 5 http://192.168.20.20/; echo "codice $?"'; R 'sudo ss -tlnp "sport = :80"; sudo systemctl kill -s CONT sito'; }
ncopenbsd() { t "nc di OpenBSD, -z -u, dalla Debian: 53 del router e 5000 della Rocky"; D 'dpkg -l netcat-openbsd 2>/dev/null | tail -1; for i in 1 2 3; do nc.openbsd -v -z -u 192.168.10.1 53; echo "codice $?"; nc.openbsd -v -z -u 192.168.20.20 5000; echo "codice $?"; sleep 2; done'; }
# mtu: la stretta di mano riesce, la risposta grande si perde per strada: «collegato, ma nessuna risposta» con il programma sano
serve() { R 'sudo systemctl stop pagina 2>/dev/null; sudo systemctl reset-failed pagina 2>/dev/null; sudo systemd-run -q --unit pagina sh -c "exec nc -l 8090 < /srv/pagina-prova"; sleep 4; sudo ss -H -tln "sport = :8090"'; }
mtu() { t "collegato e nessuna risposta, per colpa della strada (MTU)"
  R '(printf "HTTP/1.0 200 OK\r\n\r\n"; head -c 6000 /dev/zero | tr "\0" x) | sudo tee /srv/pagina-prova > /dev/null; sudo firewall-cmd -q --add-port=8090/tcp'
  D 'sudo ip link set enp0s9 mtu 1300; sudo nft add table ip provamtu; sudo nft add chain ip provamtu o "{ type filter hook output priority 0; }"; sudo nft add rule ip provamtu o icmp type destination-unreachable drop'
  serve; ar 'curl -sS -m 6 -o /dev/null http://192.168.20.20:8090/; echo "strada stretta: codice $?"'
  D 'sudo nft delete table ip provamtu; sudo ip link set enp0s9 mtu 1500'
  serve; ar 'curl -sS -m 6 -o /dev/null -w "%{size_download} byte\n" http://192.168.20.20:8090/; echo "strada a posto: codice $?"'; R 'sudo systemctl stop pagina; sudo firewall-cmd -q --remove-port=8090/tcp; sudo rm /srv/pagina-prova'; }
nomi_nc() { t "quale nc c'è"; for h in 10 20 30; do $S remoto@192.168.56.$h 'hostname; ls -l $(command -v nc) 2>&1; readlink -f $(command -v nc) /dev/null; command -v ncat curl'; done; }
for p in "$@"; do "$p"; done
