#!/usr/bin/env bash
# altri.sh: i quattro esiti dagli altri netcat (Debian) e da ncat e curl della Rocky, tre volte ciascuno. Lascia due pacchetti in più sulla Debian: dopo, inizio-07
cd "$(dirname "$0")" || exit 1; . ./amb.sh
eval "$(sed -n "/^T='/,/^'/p" affermazioni.sh)"; [ -n "$T" ] || exit 1
V() { $S remoto@192.168.56.30 "export LC_ALL=C.UTF-8
$*"; }
W() { $S remoto@192.168.56.20 "export LC_ALL=C.UTF-8
$*"; }
D 'sudo apt-get install -y netcat-openbsd netcat-traditional 2>&1 | tail -1; ls -l /etc/alternatives/nc; dpkg -l | grep netcat | cut -c1-60'
R 'sudo firewall-cmd -q --add-port=8081/tcp; sudo firewall-cmd --list-ports'
echo "== riuscita (80), rifiutata (8081), irraggiungibile (8082)"
V "$T"'for n in nc.openbsd nc.traditional; do for p in 80 8081 8082; do t "$n -v -w 5 192.168.20.20 $p"; done; done'
echo "== scaduta: la Rocky non sa più rispondere al router"
R 'sudo ip route add blackhole 192.168.20.1; cat /proc/sys/net/ipv4/conf/enp0s9/rp_filter'
V "$T"'for n in ncat nc.openbsd nc.traditional; do t "$n -v -w 5 192.168.20.20 80"; done'
R 'sudo ip route del blackhole 192.168.20.1; ip route show type blackhole'
echo "== dalla Rocky: ncat 7.92 e curl 7.76"
D 'sudo ip route add blackhole 192.168.10.77'
W "$T"'t "ncat -v -w 5 192.168.10.77 80"; t "curl -sS -m 5 http://192.168.10.77/"; t "curl -sS -m 5 http://192.168.10.1:8081/"; t "curl -sS -m 5 http://192.168.20.99/"'
D 'sudo ip route del blackhole 192.168.10.77; ip route show type blackhole'
echo "== UDP con -z: porta aperta, chiusa, firewall"
V "$T"'t "nc.openbsd -v -z -u -w 2 192.168.10.1 53"; t "nc.openbsd -v -z -u -w 2 192.168.10.1 5000"; t "nc.openbsd -v -z -u -w 2 192.168.20.20 5000"'
R 'sudo firewall-cmd -q --remove-port=8081/tcp; sudo firewall-cmd --list-ports'
