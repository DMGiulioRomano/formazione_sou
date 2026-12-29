#!/usr/bin/env bash
# affermazioni.sh <parte>...: ciò che il testo afferma e nessun riquadro prova, più ogni esito tre volte da connessioni nuove.
# Parte dalla bacheca come la lascia il passo 5: 0.0.0.0:8080 e porta aperta nel firewall.
cd "$(dirname "$0")"; . ./amb.sh
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
U() { $S remoto@192.168.56.10 "export LC_ALL=C.UTF-8
$*"; }
V() { $S remoto@192.168.56.30 "export LC_ALL=C.UTF-8
$*"; }
# t <comando>: tre volte, con il tempo; le righe uguali si contano
T='t() { local i s o; echo "\$ $*"; for i in 1 2 3; do s=$(date +%s%N); o=$(bash -c "$*" < /dev/null 2>&1; echo "codice $?"); echo "$o" | tr -d "\r" | sed -E "s/after [0-9]+ m/after … m/" | paste -sd"|" | sed "s/$/  ~$(( ($(date +%s%N)-s)/100000000 ))/" ; sleep 4; done | awk -F"  ~" "{n[\$1]++; d[\$1]=d[\$1] \" \" \$2/10} END {for (k in n) print \"   \" n[k] \"x \" k \"   (secondi:\" d[k] \")\"}"; }
'
versioni() { dico versioni; U 'ncat --version; curl --version | head -1 | cut -c1-60; readlink -f "$(command -v nc)"; uname -r; systemctl --version | head -1; tcpdump --version 2>&1 | head -1; ss -V'; V 'ncat --version; curl --version 2>&1 | head -1 | cut -c1-60; readlink -f "$(command -v nc)"; dpkg -l | grep -E "netcat|ncat|tcpdump|iproute2|nmap " | tr -s " " | cut -d" " -f1-3; uname -r; cat /etc/debian_version'; R 'ncat --version; curl --version | head -1 | cut -c1-60; readlink -f "$(command -v nc)"; uname -r; rpm -q firewalld systemd tcpdump iproute python3 NetworkManager; cat /etc/rocky-release'; }
porte() { R 'sudo firewall-cmd --add-port=8081/tcp > /dev/null; sudo firewall-cmd --list-ports'; }        # 8081: aperta e senza nessuno; solo in memoria
via() { R 'sudo firewall-cmd --reload; sudo firewall-cmd --list-ports'; }
esiti='t "ncat -v -w 5 192.168.20.20 PO"; t "curl -sS -m 5 http://192.168.20.20:PO/"'
tre() { porte; for x in "riuscita 8080" "rifiutata 8081" "firewall 8082"; do set -- $x; dico "tre volte, dalla Arch: $1"; U "$T${esiti//PO/$2}"; done
  dico "tre volte, dalla Arch: host che non c'è"; U "$T"'t "ncat -v -w 5 192.168.20.99 8080"; t "curl -sS -m 5 http://192.168.20.99:8080/"'; via; }
buio() { dico "tre volte, dalla Arch: scaduta"; D 'sudo ip route add blackhole 192.168.20.20'; U "$T"'t "ncat -v -w 5 192.168.20.20 80"; t "curl -sS -m 5 http://192.168.20.20/"; echo "senza limite:"; { time ncat -v 192.168.20.20 80; } 2>&1 | grep -v -e user -e sys; { time curl -sS http://192.168.20.20/; } 2>&1 | grep -v -e user -e sys; sysctl net.ipv4.tcp_syn_retries net.ipv4.tcp_syn_linear_timeouts'; D 'sudo ip route del blackhole 192.168.20.20; ip route show 192.168.20.20'; }
udp() { dico "UDP tre volte, dalla Arch"; R 'sudo firewall-cmd --add-port=5000/udp > /dev/null'; U "$T"'t "(echo ciao; sleep 3) | ncat -v -u 192.168.10.1 53"; t "(echo ciao; sleep 3) | ncat -v -u 192.168.10.1 5000"; t "echo ciao | ncat -v -u 192.168.10.1 5000"; t "(echo ciao; sleep 3) | ncat -v -u 192.168.20.20 5001"; echo "Rocky, porta aperta nel firewall e senza nessuno:"; t "(echo ciao; sleep 3) | ncat -v -u 192.168.20.20 5000"'; via; }
programmi() { porte; dico "gli altri nc, dalla Debian"; V "$T"'for n in nc ncat nc.traditional nc.openbsd; do command -v $n > /dev/null || continue; for p in 8080 8081 8082; do t "$n -v -w 5 192.168.20.20 $p"; done; done'; dico "dalla Rocky"; R "$T"'t "nc -v -w 5 192.168.10.1 8081"; t "curl -sS -m 5 http://192.168.10.1:8081/"; t "nc -v -w 5 192.168.20.99 80"'; via; }
raffica() { dico "venti prove di fila contro il firewall"; U 'for i in $(seq 20); do s=$(date +%s%N); ncat -w 5 192.168.20.20 8082 < /dev/null 2>/dev/null; echo -n "$(( ($(date +%s%N)-s)/1000000 )) "; done; echo ms; sysctl -n net.ipv4.icmp_ratelimit'; R 'sudo sysctl net.ipv4.icmp_ratelimit net.ipv4.icmp_ratemask net.ipv4.icmp_msgs_per_sec net.ipv4.icmp_msgs_burst'; }
verboso() { porte; dico "curl -v nei due casi"; U 'for p in 8081 8082; do curl -v -m 5 http://192.168.20.20:$p/ 2>&1 | grep -v "^\* *$"; done'; via; }
for p in "$@"; do "$p"; done
