#!/usr/bin/env bash
# Tutta la lezione da capo, dalla fine della 04, con il testo finale. Un log per parte.
cd "$(dirname "$0")"; O=../log/giro-finale
for p in ${PARTI:-prep inizio p1 p2 p2chi p3 p4 p5 p6 p7 riavvio guasto}; do ./lez05.sh $p > $O/$p.log 2>&1; echo "$p finito $(date +%T)" >> $O/avanzamento; done
