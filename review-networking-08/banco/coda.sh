#!/usr/bin/env bash
# coda.sh: gira dentro secondo-banco.sh e lancia uno dopo l'altro i comandi messi in $LAV/coda/NNN.sh; log in NNN.log, poi NNN.rc. «fine.sh» spegne.
cd "$(dirname "$0")"; . ./amb.sh; q=$LAV/coda; mkdir -p "$q"
VBoxManage list runningvms | grep -q net-rocky || { k rete-avvia > /dev/null; aspetta 10 20 30; sleep 15; }; echo "coda pronta [$(date +%T)]" > "$q/pronta"
while [ ! -e "$q/fine" ]; do for c in "$q"/*.sh; do [ -e "$c" ] || continue; [ -e "${c%.sh}.rc" ] && continue; bash "$c" > "${c%.sh}.log" 2>&1; echo $? > "${c%.sh}.rc"; done; sleep 0.5; done
k rete-spegni; spente net-debian net-arch net-rocky
