#!/usr/bin/env bash
# altri.sh: i quattro esiti dagli altri netcat (Debian) e da ncat e curl della Rocky, tre volte ciascuno. SOLO=1: solo «scaduta». Lascia due pacchetti in più sulla Debian: dopo, inizio-07
cd "$(dirname "$0")" || exit 1; . ./amb.sh
eval "$(sed -n "/^T='/,/^'/p" affermazioni.sh)"; [ -n "$T" ] || exit 1
V() { $S remoto@192.168.56.30 "export LC_ALL=C.UTF-8
$*"; }
U() { $S remoto@192.168.56.10 "export LC_ALL=C.UTF-8
$*"; }
W() { $S remoto@192.168.56.20 "export LC_ALL=C.UTF-8
$*"; }
D 'sudo apt-get install -y netcat-openbsd netcat-traditional 2>&1 | tail -1; ls -l /etc/alternatives/nc; dpkg -l | grep netcat | cut -c1-60'
R 'sudo firewall-cmd -q --add-port=8081/tcp; sudo firewall-cmd --list-ports'
[ -n "$SOLO" ] || echo "== riuscita (80), rifiutata (8081), irraggiungibile (8082)"
[ -n "$SOLO" ] || V "$T"'for n in nc.openbsd nc.traditional; do for p in 80 8081 8082; do t "$n -v -w 5 192.168.20.20 $p"; done; done'
echo "== scaduta: il sito congelato con la fila piena, così ARP continua a rispondere"
# (una rotta blackhole sulla Rocky verso il router zittisce anche ARP: dopo un po' il router risponde da solo «No route to host»)
R 'sudo systemctl kill -s STOP sito'
U 'for i in 1 2 3 4 5 6 7; do curl -s -m 2 http://192.168.20.20/; done; echo "fila riempita"'
V "$T"'for n in ncat nc.openbsd nc.traditional; do t "$n -v -w 5 192.168.20.20 80"; done; ip neigh show 192.168.20.20'
R 'sudo ss -tln "sport = :80"; sudo systemctl kill -s CONT sito'
[ -z "$SOLO" ] || exit 0
echo "== dalla Rocky: ncat 7.92 e curl 7.76"
D 'sudo ip route add blackhole 192.168.10.77'
W "$T"'t "ncat -v -w 5 192.168.10.77 80"; t "curl -sS -m 5 http://192.168.10.77/"; t "curl -sS -m 5 http://192.168.10.1:8081/"; t "curl -sS -m 5 http://192.168.20.99/"'
D 'sudo ip route del blackhole 192.168.10.77; ip route show type blackhole'
echo "== UDP con -z: porta aperta, chiusa, firewall"
V "$T"'t "nc.openbsd -v -z -u -w 2 192.168.10.1 53"; t "nc.openbsd -v -z -u -w 2 192.168.10.1 5000"; t "nc.openbsd -v -z -u -w 2 192.168.20.20 5000"'
R 'sudo firewall-cmd -q --remove-port=8081/tcp; sudo firewall-cmd --list-ports'
