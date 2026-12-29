#!/usr/bin/env bash
# fila.sh: il sito congelato e la fila piena. Con quante connessioni in attesa la Rocky smette di rispondere al SYN?
cd "$(dirname "$0")" || exit 1; . ./amb.sh
U() { $S remoto@192.168.56.10 "export LC_ALL=C.UTF-8
$*"; }
R 'sudo ss -tlnp "sport = :80"; sudo systemctl kill -s STOP sito'
D 'sudo timeout 60 tcpdump -l -n -i any "tcp port 80 and (tcp[tcpflags] & tcp-syn != 0)" 2> /dev/null' > ../log/cap & sleep 4
U 'for i in 1 2 3 4 5 6 7 8 9; do curl -sS -m 3 http://192.168.20.20/ 2>&1 | sed "s/^/$i: /"; done'
R 'sudo ss -tlnp "sport = :80"'; wait
echo "SYN entrati nel router, usciti verso la Rocky, risposte tornate:"
grep -c 'enp0s9 In.*\[S\]' ../log/cap; grep -c 'enp0s10 Out.*\[S\]' ../log/cap; grep -c 'enp0s10 In.*\[S.\]' ../log/cap
R 'sudo systemctl kill -s CONT sito'; sleep 5
U 'curl -sS -m 5 http://192.168.20.20/; echo "codice $?"'; R 'sudo ss -tlnp "sport = :80"'
