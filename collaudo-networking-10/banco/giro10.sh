#!/usr/bin/env bash
# giro10.sh <nome>: la lezione 10 dall'istantanea inizio-10 al ritorno, con il guasto e la riparazione più semplice,
# e l'impronta dei file prima e dopo. Log in ../log/<nome>/. La riparazione è in SPOILER-casi10.sh (g1).
cd "$(dirname "$0")"; . ./amb.sh; export KIT L LOG=../log/$1; mkdir -p "$LOG"; rm -f "$LOG/P"
fase() { local t=$SECONDS n=$1; shift; "$@" > "$LOG/$n.log" 2>&1; echo "$(date +%T) $n: codice $? ($((SECONDS - t)) s)"; }
k rete-spegni > /dev/null 2>&1; spente net-debian net-arch net-rocky
(cd "$KIT" && NOME=inizio-10 make rete-ripristina) 2>&1 | tail -1
fase 00-inizio ./lez10.sh inizio; fase 00-impronta ./impronta.sh "$LOG/impronta.prima"
for p in 1 2 3 4 5 6 7 8; do fase "0$p-passo$p" ./lez10.sh p$p; done
fase 09-guasto ./lez10.sh guasto sintomo; fase SPOILER-10-riparazione bash -c 'sed "/^for c in/,\$d" SPOILER-casi10.sh > /tmp/g.sh; . /tmp/g.sh; g1'; fase 11-verifica ./lez10.sh verifica
fase 12-ritorno ./lez10.sh fine; fase 13-impronta ./impronta.sh "$LOG/impronta.dopo"; fase 14-spegni ./lez10.sh spegni
echo "differenze fra prima e dopo:"; diff "$LOG/impronta.prima" "$LOG/impronta.dopo" && echo nessuna
