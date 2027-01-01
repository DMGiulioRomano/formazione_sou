#!/usr/bin/env bash
# passo9-tardi.sh: il passo 9 di chi, fra «arma il ritorno» e «Tieni», lascia passare più di tre minuti. Riporta la Rocky a prima del passo 9 e segue il testo
cd "$(dirname "$0")"; . ./amb.sh; L=${L:-$KIT/studio/lezioni/networking/08-firewall.md}; export L
R 'sudo firewall-cmd -q --permanent --zone=public --change-interface=enp0s8; sudo firewall-cmd -q --permanent --delete-zone=gestione; sudo firewall-cmd -q --permanent --zone=public --add-service=cockpit --add-service=dhcpv6-client; sudo firewall-cmd -q --reload; sudo firewall-cmd --get-active-zones; sudo firewall-cmd --zone=public --list-services; nmcli -g connection.zone connection show gestione'
RY() { local t; t=$(mktemp); ./blocchi.py "$L" "$(./blocchi.py "$L" | awk -F' [|] ' -v d="$1" 'index($2,"9.")==1 && index($3,d)==1 {print $1+0}' | tail -1)" > $t; printf '\n## %s [%s]\n' "$1" "$(date +%T)"; R "$(cat $t)"; rm $t; }
RY 'Sulla Rocky: una zona'; RY 'Sulla Rocky: arma'; date +%T; sleep 190
RY 'Sulla Rocky'; echo '-- dalla gestione il sito:'; curl -sS -m 5 http://192.168.56.20/; echo "codice $?"
