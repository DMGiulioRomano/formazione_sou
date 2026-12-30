#!/usr/bin/env bash
# dal-nulla.sh: aspetta installa-deb.sh e prep-rocky.sh, poi porta il banco alla fine della lezione 07 (VM spente)
cd "$(dirname "$0")"; . ./amb.sh; set -e
while pgrep -f 'qemu-system.*deb-inst.qcow2' >/dev/null || pgrep -f 'qemu-system.*base-rocky.qcow2,if' >/dev/null; do sleep 3; done
echo "immagini pronte [$(date +%T)]"
[ -f "$LAV/vm/base-deb.qcow2" ] || cp "$LAV/vm/deb-inst.qcow2" "$LAV/vm/base-deb.qcow2"
./prep-disco.sh "$LAV/vm/base-deb.qcow2" ./prep-deb.sh "$(cat "$LAV/vm/key.pub")" > "$LAV/log/prep-deb-chroot.log" 2>&1
echo "deb-base pronta [$(date +%T)]"
./prepara-banco.sh > ../log/prepara-banco.log 2>&1; echo "banco: codice $? [$(date +%T)]"
# Dalla fine della lezione 05 all'inizio della 07: la lezione 06 per intero, tranne il guasto e i passi 1, 2 e 8, che non cambiano niente
./lez06.sh inizio p3 p4 p5 nomi p6 p7 riavvio stato fine > ../log/prep-lez06.log 2>&1; echo "lezione 06: codice $? [$(date +%T)]"
# Dall'inizio alla fine della lezione 07: il sito su tutti gli indirizzi (passo 5), la bacheca che nasce e se ne va (passo 8)
LOG=../log/prep07 ./lez07.sh inizio p5 riavvio togli resto fine > ../log/prep-lez07.log 2>&1; echo "lezione 07: codice $? [$(date +%T)]"
