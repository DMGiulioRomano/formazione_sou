#!/usr/bin/env bash
# fino-a-10.sh: dalla fine della lezione 07 (dove arriva dal-nulla.sh) all'inizio della 10: la lezione 08 dal suo «Stato finale»,
# un riavvio, i flussi, e le VM spente. Parte dall'istantanea inizio-08, che fa «inizio».
cd "$(dirname "$0")"; . ./amb.sh; export L=$KIT/studio/lezioni/networking/08-firewall.md LOG=../log/prep08; mkdir -p $LOG
./lez08.sh inizio finale > ../log/prep-lez08.log 2>&1; echo "lezione 08, stato finale: codice $? [$(date +%T)]"
R 'systemctl is-active firewalld; sudo firewall-cmd --get-active-zones'
k rete-spegni > /dev/null; spente net-debian net-arch net-rocky; k rete-avvia > /dev/null; aspetta 10 20 30; sleep 8
TUTTI=1 ./flussi.sh finale | tee ../log/prep-flussi08.log | grep -vc '^ok ' | sed 's/^/flussi non ok: /'
k rete-spegni > /dev/null; spente net-debian net-arch net-rocky; k rete-stato | head -5; echo "banco all'inizio della 10 [$(date +%T)]"
