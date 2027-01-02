#!/usr/bin/env bash
# esplora2.sh: passi 3 e 4: vicini sulla rete di gestione, poi verso il router con le regole della 08
cd "$(dirname "$0")"; . ./amb.sh; t=$(mktemp -d)
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
RK=$(R "ip -6 -br addr show enp0s8" | grep -o 'fe80[^/]*'); AR8=fe80::a00:27ff:fe00:a02; DL=fe80::a00:27ff:fe00:1e03
echo "rocky enp0s8 $RK"
dico "Arch senza zona"; A "su remoto -c 'ping -c 2 $RK; echo codice \$?; ssh remoto@$RK true; echo codice \$?; curl -s -S http://[$RK]/; echo \$?'" 2>&1
R "sudo ip -6 neigh flush dev enp0s8; sudo timeout 9 tcpdump -n -e -l -i enp0s8 icmp6" > $t/td 2>&1 & sleep 3.5
dico "con zona"; A "ip -6 neigh flush dev enp0s8; su remoto -c 'ping -c 2 $RK%enp0s8; echo codice \$?'; ip -6 neigh" 2>&1; wait; cat $t/td
dico "tutti i vicini"; A "su remoto -c 'ping -c 2 ff02::1%enp0s8; echo; ping -c 2 ff02::2%enp0s8'; ip -6 neigh; ip -6 maddr show dev enp0s8" 2>&1
dico "ssh"; A "su remoto -c 'ssh -o BatchMode=yes -o StrictHostKeyChecking=no remoto@$RK%enp0s8 true; curl -sS -m 5 http://[$RK%enp0s8]/; ncat -z -v -w 3 $RK%enp0s8 22'" 2>&1
dico "verso il router, regole 08"
D "sudo timeout 9 tcpdump -n -e -l -i enp0s9 icmp6" > $t/td 2>&1 & sleep 3.5
A "ip -6 neigh flush dev enp0s9; su remoto -c 'ping -c 2 $DL%enp0s9; echo codice \$?'; ip -6 neigh show dev enp0s9" 2>&1; wait; cat $t/td
dico "gestione verso router"; A "su remoto -c 'ping -c 2 fe80::a00:27ff:fe00:1e02%enp0s8'" 2>&1; rm -r $t
