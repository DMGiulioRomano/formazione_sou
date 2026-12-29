#!/usr/bin/env bash
# SPOILER. Il guasto rifatto sul banco intero dopo ogni riparazione, poi la lezione rifatta senza ripristino, lo stato finale e il ritorno a inizio-07.
cd "$(dirname "$0")"; . ./amb.sh; C=${CORRETTO:-/home/user/pr23c}; PR=$KIT; L=../log
KIT=$C PATH="$LAV/vm/bin32:$PATH" ./SPOILER-banco07.sh lancia r3 riavvio > $L/SPOILER-banco-guasto2.log 2>&1
KIT=$C PATH="$LAV/vm/bin32:$PATH" ./SPOILER-banco07.sh buco > $L/SPOILER-banco-buco-corretto.log 2>&1
KIT=$PR ./SPOILER-banco07.sh lancia r2 > $L/SPOILER-banco-guasto3.log 2>&1; ./lez07.sh resto >> $L/SPOILER-banco-guasto3.log 2>&1
./lez07.sh bacheca p1 p3 p4 p5 togli resto fine > $L/giro2-senza-ripristino.log 2>&1; spente net-debian net-arch net-rocky
NOME=fine-07 k rete-istantanea > $L/stato-finale.log 2>&1
{ ./lez07.sh rifare; k rete-avvia; aspetta 10 20 30; sleep 15; ./lez06.sh nomi stato; R 'ls /srv /etc/systemd/system/*.service; ls /etc/systemd/system | grep -c sito'; } > $L/ritorno-inizio.log 2>&1
{ k rete-spegni; spente net-debian net-arch net-rocky; NOME=fine-07 k rete-ripristina; k rete-avvia; aspetta 10 20 30; sleep 15; ./lez06.sh nomi stato; R 'ls /srv /etc/systemd/system/*.service'; ./lez07.sh resto; } >> $L/stato-finale.log 2>&1
echo "giro guasto finito [$(date +%T)]" >> $LAV/log/dal-nulla.log
