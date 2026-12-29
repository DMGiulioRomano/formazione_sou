#!/usr/bin/env bash
# Dalla fine della lezione, a guasto riparato: spegni, istantanea dello stato finale, ritorno a inizio-07 (comando della lezione),
# controllo che sia la fine della 06; poi l'istantanea dello stato finale, ripresa e riaccesa: deve essere uguale.
cd "$(dirname "$0")"; . ./amb.sh; export LOG=${LOG:-../log/istantanee}; mkdir -p "$LOG"
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
ferme() { spente net-debian net-arch net-rocky; [ -z "$(VBoxManage list runningvms)" ] || { VBoxManage list runningvms; echo "VM ancora accese"; exit 1; }; }
su() { k rete-avvia > /dev/null; aspetta 10 20 30; sleep 20; }
L=$KIT/studio/lezioni/networking/07-porte-tcp-udp.md
blocco() { ./blocchi.py "$L" "$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" 'index($2,s)==1 && index($3,t)==1 {print $1+0; exit}')"; }
./lez07.sh fine; ferme
dico "istantanea dello stato finale"; NOME=fine-07 k rete-istantanea | tail -1
T="$(blocco Tornare 'Sul Mac, a VM')"; dico "Tornare: $T"; (cd "$KIT" && bash -c "$T" < /dev/null) | grep -v "^0%"
su; ./lez07.sh stato > "$LOG/stato-inizio-07.log" 2>&1; k rete-spegni; ferme
dico "lo stato finale, da un'istantanea"; NOME=fine-07 k rete-ripristina | grep -v '^0%'; su; ./lez07.sh stato > "$LOG/stato-fine-07.log" 2>&1; ./lez07.sh rimasto
dico "differenze fra l'inizio e la fine della 07 (non devono essercene)"
d() { sed 's/pid=[0-9]*/pid=…/; s/\[[0-9:]*\]$//' "$1"; }; diff <(d "$LOG/stato-inizio-07.log") <(d "$LOG/stato-fine-07.log") && echo "nessuna"
